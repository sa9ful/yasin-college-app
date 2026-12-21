import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/language.dart';
import '../data/notice_alerts.dart';
import '../models/notice.dart';

/// Lets each person choose which sections' new notices notify them.
Future<void> showAlertSettings(BuildContext context) async {
  var on = await NoticeAlerts.enabled();
  final cats = await NoticeAlerts.categories();
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) {
        Future<void> save() => NoticeAlerts.setPrefs(on: on, cats: cats);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(ctx.tr('নোটিশের নোটিফিকেশন', 'Notice notifications'),
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(
                ctx.tr(
                    'নতুন নোটিশ এলে রিংটোনসহ জানাবে। সকাল ৭টা থেকে রাত ১০টা পর্যন্ত প্রায় প্রতি ঘণ্টায় খোঁজ নেওয়া হয়।',
                    'Get a chime when a new notice is posted. The app checks about every hour from 7 am to 10 pm.'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.notifications_active_rounded,
                    color: AppColors.primary),
                title: Text(ctx.tr('নোটিফিকেশন চালু', 'Notifications on')),
                value: on,
                onChanged: (v) {
                  setLocal(() => on = v);
                  save();
                  if (v) NoticeAlerts.askPermission();
                },
              ),
              const Divider(),
              for (final c in NoticeCategory.values)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  enabled: on,
                  title: Text(ctx.tr(c.bn, c.en)),
                  value: cats.contains(c),
                  onChanged: (v) {
                    setLocal(() => v == true ? cats.add(c) : cats.remove(c));
                    save();
                  },
                ),
            ]),
          ),
        );
      },
    ),
  );
}
