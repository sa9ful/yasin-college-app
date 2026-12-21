import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/app_colors.dart';
import '../core/college_info.dart';
import '../core/language.dart';
import '../data/storage_service.dart';

const double kA4Width = 595;
const double kA4Height = 842;

/// Shows an A4 page drawn with Flutter (so Bangla prints correctly) and
/// saves it as a PDF.
class DocPreviewScreen extends StatefulWidget {
  const DocPreviewScreen(
      {super.key,
      required this.title,
      required this.fileName,
      required this.page});
  final String title;
  final String fileName;
  final Widget page;

  @override
  State<DocPreviewScreen> createState() => _DocPreviewScreenState();
}

class _DocPreviewScreenState extends State<DocPreviewScreen> {
  final _key = GlobalKey();
  bool _busy = false;

  Future<void> _save() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final ok = context.tr('PDF সেভ হয়েছে', 'PDF saved');
    final bad = context.tr('সেভ করা যায়নি', 'Could not save');
    try {
      final b =
          _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: 3);
      final png = (await img.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
      final doc =
          pw.Document(title: widget.fileName, creator: 'Yasin College app');
      doc.addPage(pw.Page(
        pageFormat: PdfPageFormat(kA4Width, kA4Width * img.height / img.width),
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fill),
      ));
      if (await StorageService.saveCopy(
          '${widget.fileName}.pdf', await doc.save())) {
        messenger.showSnackBar(SnackBar(content: Text(ok)));
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(bad)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFDDE4EE),
        appBar: AppBar(title: Text(widget.title)),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton.icon(
              onPressed: _busy ? null : _save,
              style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52)),
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.picture_as_pdf_rounded),
              label: Text(context.tr('PDF ডাউনলোড', 'Download PDF')),
            ),
          ),
        ),
        body: InteractiveViewer(
          maxScale: 4,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: FittedBox(
              fit: BoxFit.fitWidth,
              child: DecoratedBox(
                decoration: const BoxDecoration(boxShadow: [
                  BoxShadow(color: Color(0x33000000), blurRadius: 12)
                ]),
                child: RepaintBoundary(
                  key: _key,
                  child: MediaQuery(
                    data:
                        const MediaQueryData(textScaler: TextScaler.noScaling),
                    child: Container(
                      width: kA4Width,
                      constraints: const BoxConstraints(minHeight: kA4Height),
                      color: Colors.white,
                      padding: const EdgeInsets.fromLTRB(36, 30, 36, 30),
                      child: DefaultTextStyle(
                        style: const TextStyle(
                            fontFamily: 'Kalpurush',
                            fontSize: 10.5,
                            color: Color(0xFF1B2230)),
                        child: widget.page,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// College name block at the top of printed pages.
class DocLetterhead extends StatelessWidget {
  const DocLetterhead({super.key, required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => Column(children: [
        Row(children: [
          Image.asset('assets/images/logo.png', width: 54, height: 54),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(CollegeInfo.nameBn,
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark)),
              Text(CollegeInfo.nameEn,
                  style: const TextStyle(
                      fontFamily: 'Carlito',
                      fontSize: 11,
                      color: AppColors.primaryDark)),
              Text('স্থাপিত ১৯৬৮ · EIIN ${toBnDigits(CollegeInfo.eiin)}',
                  style:
                      const TextStyle(fontSize: 9.5, color: Color(0xFF5B6472))),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        Container(height: 2, color: AppColors.primary),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(title,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 12),
      ]);
}

/// Two-column table of label / value rows.
class DocTable extends StatelessWidget {
  const DocTable({super.key, required this.rows, this.heading});
  final List<(String, String)> rows;
  final String? heading;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (heading != null)
            Container(
              color: const Color(0xFFE8F0FB),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(heading!,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark,
                      fontSize: 11.5)),
            ),
          Table(
            columnWidths: const {0: FixedColumnWidth(150)},
            border: TableBorder.all(color: const Color(0xFFCBD3DE), width: 0.7),
            children: [
              for (final (k, v) in rows)
                TableRow(children: [
                  Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      child: Text(k,
                          style: const TextStyle(color: Color(0xFF5B6472)))),
                  Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      child: Text(v.isEmpty ? '—' : v,
                          style: const TextStyle(fontWeight: FontWeight.w600))),
                ]),
            ],
          ),
          const SizedBox(height: 10),
        ],
      );
}
