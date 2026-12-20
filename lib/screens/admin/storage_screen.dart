import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/language.dart';
import '../../data/repositories.dart';
import '../../data/storage_service.dart';
import '../../models/notice.dart';
import 'delete_notices_screen.dart';

/// The free plan's database holds 1 GB.
const int kDatabaseLimit = 1024 * 1024 * 1024;

/// Rough size of the notices themselves (text, with Firestore's indexes).
int estimateNoticeBytes(Iterable<Notice> notices) => notices.fold(0, (acc, n) {
      final text = utf8
          .encode(n.titleBn + n.titleEn + n.bodyBn + n.bodyEn + n.createdByName)
          .length;
      return acc + (text + 400 + n.attachments.length * 200) * 2;
    });

String formatBytes(int b, AppLang lang) {
  String out;
  if (b >= 1024 * 1024 * 1024) {
    out = '${(b / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  } else if (b >= 1024 * 1024) {
    out = '${(b / (1024 * 1024)).toStringAsFixed(1)} MB';
  } else {
    out = '${(b / 1024).toStringAsFixed(0)} KB';
  }
  return lang == AppLang.bn ? toBnDigits(out) : out;
}

/// Super Admin: how much of the free 1 GB is used, with a ring chart.
class StorageScreen extends StatefulWidget {
  const StorageScreen({super.key});

  @override
  State<StorageScreen> createState() => _StorageScreenState();
}

class _StorageScreenState extends State<StorageScreen> {
  late Future<({int files, int notices})> _f = _load();

  Future<({int files, int notices})> _load({bool recount = false}) async {
    final files = await StorageService.fileBytes(recount: recount);
    final notices = await noticeRepository.watchNotices().first;
    return (files: files, notices: estimateNoticeBytes(notices));
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return Scaffold(
      appBar:
          AppBar(title: Text(context.tr('ডেটাবেসের জায়গা', 'Database space'))),
      body: FutureBuilder<({int files, int notices})>(
        future: _f,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
                child: Text(context.tr('হিসাব আনা যায়নি', 'Could not load')));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final used = snap.data!.files + snap.data!.notices;
          final ratio = (used / kDatabaseLimit).clamp(0.0, 1.0);
          final warn = ratio >= 0.8;
          final color = warn ? const Color(0xFFD93B3B) : AppColors.primary;
          final pct = (ratio * 100).toStringAsFixed(ratio < 0.1 ? 1 : 0);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Center(
                child: SizedBox(
                  width: 220,
                  height: 220,
                  child: CustomPaint(
                    painter: _RingPainter(ratio, color),
                    child: Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(
                            lang == AppLang.bn
                                ? '${toBnDigits(pct)}%'
                                : '$pct%',
                            style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w700,
                                color: color)),
                        Text(context.tr('ব্যবহৃত', 'used'),
                            style: const TextStyle(
                                color: AppColors.textSecondary)),
                      ]),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (warn)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDECEC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(children: [
                    const Icon(Icons.warning_amber_rounded,
                        color: Color(0xFFD93B3B)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(context.tr(
                          'জায়গা প্রায় ভরে গেছে। পুরনো নোটিশ মুছে দিন, অথবা Blaze প্ল্যান চালু করুন।',
                          'Space is almost full. Delete old notices, or switch to the Blaze plan.')),
                    ),
                  ]),
                ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(children: [
                    _row(context.tr('মোট জায়গা', 'Total space'),
                        formatBytes(kDatabaseLimit, lang), Colors.black12),
                    _row(context.tr('খরচ হয়েছে', 'Used'),
                        formatBytes(used, lang), color),
                    _row(
                        context.tr('বাকি আছে', 'Free'),
                        formatBytes(math.max(0, kDatabaseLimit - used), lang),
                        const Color(0xFFDCE7F7)),
                    const Divider(height: 22),
                    _row(
                        context.tr(
                            'ফাইল (ছবি, PDF, APK)', 'Files (images, PDF, APK)'),
                        formatBytes(snap.data!.files, lang),
                        null),
                    _row(context.tr('নোটিশের লেখা', 'Notice text'),
                        formatBytes(snap.data!.notices, lang), null),
                  ]),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                context.tr(
                    'এটা অ্যাপের নিজের হিসাব, Firebase-এর আসল মাপের কাছাকাছি। ২ বছরের পুরনো নোটিশ নিজে থেকেই মুছে যায় ("স্থায়ী রাখুন" দেওয়াগুলো ছাড়া)।',
                    "This is the app's own estimate, close to Firebase's real figure. Notices older than 2 years are removed automatically (except those marked \"keep permanently\")."),
                style: const TextStyle(
                    fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50)),
                onPressed: () async {
                  await Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const DeleteNoticesScreen()));
                  if (mounted) setState(() => _f = _load());
                },
                icon: const Icon(Icons.delete_sweep_rounded),
                label:
                    Text(context.tr('পুরনো নোটিশ মুছুন', 'Delete old notices')),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => setState(() => _f = _load(recount: true)),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(context.tr('আবার গুনে দেখুন', 'Recount')),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _row(String label, String value, Color? dot) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          if (dot != null) ...[
            Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
            const SizedBox(width: 10),
          ],
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.ratio, this.color);
  final double ratio;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 22.0;
    final rect = Rect.fromCircle(
        center: size.center(Offset.zero),
        radius: size.shortestSide / 2 - stroke / 2);
    canvas.drawArc(
        rect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..color = const Color(0xFFDCE7F7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke);
    if (ratio <= 0) return;
    canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * math.max(ratio, 0.01),
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.ratio != ratio || old.color != color;
}
