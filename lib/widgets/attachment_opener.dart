import 'package:flutter/material.dart';

import '../core/language.dart';
import '../core/links.dart';
import '../data/storage_service.dart';
import '../models/notice.dart';

/// Opens an attachment: web links in the browser, files stored in the
/// database are downloaded once (with a progress wheel) and opened in
/// the phone's viewer.
Future<void> openAttachment(BuildContext context, NoticeAttachment a) async {
  if (a.url.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(context.tr('এটি নমুনা নোটিশ, আসল ফাইল যুক্ত হলে খুলবে',
          'Sample notice: the real file will open once added')),
    ));
    return;
  }
  if (!StorageService.isFirestoreFile(a.url)) {
    await openLink(context, a.url);
    return;
  }

  final progress = ValueNotifier<double>(0);
  final messenger = ScaffoldMessenger.of(context);
  final failText = context.tr('ফাইলটি খোলা যায়নি', 'Could not open the file');
  final noViewer = context.tr('এই ধরনের ফাইল খোলার অ্যাপ ফোনে নেই',
      'No app on this phone can open this file');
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

  try {
    final file = await StorageService.downloadFirestoreFile(a.url,
        fileName: a.name, onProgress: (v) => progress.value = v);
    if (dialogOpen) nav.pop();
    final ok = await StorageService.openLocal(file);
    if (!ok) messenger.showSnackBar(SnackBar(content: Text(noViewer)));
  } catch (_) {
    if (dialogOpen) nav.pop();
    messenger.showSnackBar(SnackBar(content: Text(failText)));
  }
}
