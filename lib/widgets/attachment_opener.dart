import 'dart:io';

import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

import '../core/app_colors.dart';
import '../core/language.dart';
import '../core/links.dart';
import '../data/storage_service.dart';
import '../models/notice.dart';

/// Opens an attachment. PDFs and pictures open inside the app, with a
/// download button. Word and other files open in the phone's own app.
/// Web links open in the browser. A file is fetched only once, later
/// openings use the copy on the phone (no database reads).
Future<void> openAttachment(BuildContext context, NoticeAttachment a) async {
  if (a.url.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(context.tr('এটি নমুনা নোটিশ, আসল ফাইল যুক্ত হলে খুলবে',
          'Sample notice: the real file will open once added')),
    ));
    return;
  }
  if (a.type == AttachmentType.link) {
    await openLink(context, a.url);
    return;
  }

  final progress = ValueNotifier<double>(0);
  final messenger = ScaffoldMessenger.of(context);
  final failText = context.tr('ফাইলটি খোলা যায়নি', 'Could not open the file');
  final noViewer = context.tr(
      'এই ধরনের ফাইল খোলার অ্যাপ ফোনে নেই, ডাউনলোড করে রাখতে পারেন',
      'No app on this phone can open this file, you can download it');
  final downloadLabel = context.tr('ডাউনলোড', 'Download');
  final nav = Navigator.of(context, rootNavigator: true);
  var dialogOpen = true;
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      content: ValueListenableBuilder<double>(
        valueListenable: progress,
        builder: (ctx, v, _) => Row(children: [
          SizedBox(
            width: 36,
            height: 36,
            child: CircularProgressIndicator(
                value: v == 0 ? null : v, strokeWidth: 4),
          ),
          const SizedBox(width: 16),
          Expanded(child: Text(ctx.tr('ফাইল আনা হচ্ছে…', 'Getting the file…'))),
        ]),
      ),
    ),
  ).whenComplete(() => dialogOpen = false);

  File file;
  try {
    file = await StorageService.fetchFile(a.url, a.name,
        onProgress: (v) => progress.value = v);
  } catch (_) {
    if (dialogOpen) nav.pop();
    messenger.showSnackBar(SnackBar(content: Text(failText)));
    return;
  }
  if (dialogOpen) nav.pop();

  final type =
      a.type == AttachmentType.document ? attachmentTypeFor(a.name) : a.type;
  if (type == AttachmentType.pdf || type == AttachmentType.image) {
    nav.push(MaterialPageRoute(
        builder: (_) =>
            FileViewerScreen(file: file, name: a.name, type: type)));
    return;
  }
  final ok = await StorageService.openLocal(file);
  if (!ok) {
    messenger.showSnackBar(SnackBar(
      content: Text(noViewer),
      action: SnackBarAction(
        label: downloadLabel,
        onPressed: () =>
            StorageService.saveCopy(a.name, file.readAsBytesSync()),
      ),
    ));
  }
}

/// Reads a PDF (zoom with two fingers, scroll pages) or a picture inside
/// the app, with a download button in the top bar.
class FileViewerScreen extends StatefulWidget {
  const FileViewerScreen(
      {super.key, required this.file, required this.name, required this.type});

  final File file;
  final String name;
  final AttachmentType type;

  @override
  State<FileViewerScreen> createState() => _FileViewerScreenState();
}

/// About 3x the page size, capped so huge pages don't run out of memory.
Future<PdfPageImage?> _sharpPage(PdfPage page) {
  final scale = (3200 / (page.width > page.height ? page.width : page.height))
      .clamp(1.0, 3.5);
  return page.render(
    width: page.width * scale,
    height: page.height * scale,
    format: PdfPageImageFormat.jpeg,
    quality: 95,
    backgroundColor: '#ffffff',
  );
}

class _FileViewerScreenState extends State<FileViewerScreen> {
  PdfController? _pdf;
  int _page = 1;
  int _pages = 0;

  @override
  void initState() {
    super.initState();
    if (widget.type == AttachmentType.pdf) {
      _pdf = PdfController(document: PdfDocument.openFile(widget.file.path));
    }
  }

  @override
  void dispose() {
    _pdf?.dispose();
    super.dispose();
  }

  Future<void> _download() async {
    final messenger = ScaffoldMessenger.of(context);
    final done = context.tr('ফাইলটি সেভ হয়েছে', 'File saved');
    final fail = context.tr('সেভ করা যায়নি', 'Could not save');
    try {
      final ok = await StorageService.saveCopy(
          widget.name, await widget.file.readAsBytes());
      if (ok) messenger.showSnackBar(SnackBar(content: Text(done)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(fail)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE9EEF6),
      appBar: AppBar(
        title: Text(widget.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16)),
        actions: [
          IconButton(
            tooltip: context.tr('অন্য অ্যাপে খুলুন', 'Open in another app'),
            icon: const Icon(Icons.open_in_new_rounded),
            onPressed: () => StorageService.openLocal(widget.file),
          ),
          IconButton(
            tooltip: context.tr('ডাউনলোড', 'Download'),
            icon: const Icon(Icons.download_rounded),
            onPressed: _download,
          ),
        ],
      ),
      body: widget.type == AttachmentType.image
          ? InteractiveViewer(
              maxScale: 6,
              child: Center(child: Image.file(widget.file)),
            )
          : Stack(children: [
              // Pages are drawn as sharp pictures (3x) so small Bangla text
              // stays readable; pinch to zoom.
              PdfView(
                controller: _pdf!,
                scrollDirection: Axis.vertical,
                renderer: _sharpPage,
                backgroundDecoration:
                    const BoxDecoration(color: Color(0xFFE9EEF6)),
                onDocumentLoaded: (d) => setState(() => _pages = d.pagesCount),
                onPageChanged: (p) => setState(() => _page = p),
                builders: PdfViewBuilders<DefaultBuilderOptions>(
                  options: const DefaultBuilderOptions(),
                  errorBuilder: (_, __) => Center(
                      child: Text(context.tr(
                          'PDF খোলা যায়নি', 'Could not open the PDF'))),
                ),
              ),
              if (_pages > 1)
                Positioned(
                  bottom: 16,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primaryDark.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        context.tr(
                            'পৃষ্ঠা ${toBnDigits('$_page')} / ${toBnDigits('$_pages')}',
                            'Page $_page / $_pages'),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ),
            ]),
    );
  }
}
