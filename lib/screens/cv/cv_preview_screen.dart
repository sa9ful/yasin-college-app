import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/app_colors.dart';
import '../../core/language.dart';
import '../../data/storage_service.dart';
import 'cv_data.dart';
import 'cv_template.dart';

/// Shows the finished CV and saves it as a PNG picture or a PDF file.
class CvPreviewScreen extends StatefulWidget {
  const CvPreviewScreen({super.key, required this.data});

  final CvData data;

  @override
  State<CvPreviewScreen> createState() => _CvPreviewScreenState();
}

class _CvPreviewScreenState extends State<CvPreviewScreen> {
  final _key = GlobalKey();
  bool _busy = false;

  String get _baseName {
    final n = widget.data.name
        .trim()
        .replaceAll(RegExp(r'[^\w\u0980-\u09FF]+'), '_')
        .replaceAll(RegExp(r'_+$'), '');
    return n.isEmpty ? 'CV' : '${n}_CV';
  }

  Future<ui.Image> _capture() async {
    final boundary =
        _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    return boundary.toImage(pixelRatio: 3);
  }

  Future<void> _export(bool pdf) async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final saved = context.tr('সিভি সেভ হয়েছে', 'CV saved');
    final failed = context.tr('সেভ করা যায়নি', 'Could not save');
    try {
      final image = await _capture();
      final png = (await image.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
      bool ok;
      if (pdf) {
        final w = CvTemplate.pageWidth;
        final h = w * image.height / image.width;
        final doc = pw.Document(title: _baseName, creator: 'Yasin College app');
        doc.addPage(pw.Page(
          pageFormat: PdfPageFormat(w, h),
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fill),
        ));
        ok = await StorageService.saveCopy('$_baseName.pdf', await doc.save());
      } else {
        ok = await StorageService.saveCopy('$_baseName.png', png);
      }
      if (ok) messenger.showSnackBar(SnackBar(content: Text(saved)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFDDE4EE),
      appBar: AppBar(title: Text(context.tr('আপনার সিভি', 'Your CV'))),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _busy ? null : () => _export(true),
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50)),
                icon: const Icon(Icons.picture_as_pdf_rounded),
                label: Text(context.tr('PDF ডাউনলোড', 'Download PDF')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: _busy ? null : () => _export(false),
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.logoGreen,
                    minimumSize: const Size.fromHeight(50)),
                icon: const Icon(Icons.image_rounded),
                label: Text(context.tr('ছবি (PNG)', 'Image (PNG)')),
              ),
            ),
          ]),
        ),
      ),
      body: Stack(children: [
        InteractiveViewer(
          maxScale: 4,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: FittedBox(
              fit: BoxFit.fitWidth,
              child: DecoratedBox(
                decoration: const BoxDecoration(boxShadow: [
                  BoxShadow(color: Color(0x33000000), blurRadius: 12),
                ]),
                child: RepaintBoundary(
                  key: _key,
                  child: CvTemplate(data: widget.data),
                ),
              ),
            ),
          ),
        ),
        if (_busy)
          const ColoredBox(
            color: Color(0x55FFFFFF),
            child: Center(child: CircularProgressIndicator()),
          ),
      ]),
    );
  }
}
