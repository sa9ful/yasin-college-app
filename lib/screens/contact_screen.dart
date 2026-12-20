import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/college_info.dart';
import '../core/language.dart';
import '../core/links.dart';

class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bn = context.isBn;
    final items = [
      (
        icon: Icons.location_on_rounded,
        title: context.tr('ঠিকানা', 'Address'),
        value: bn ? CollegeInfo.addressBn : CollegeInfo.addressEn,
        action: Icons.map_rounded,
        url: CollegeInfo.mapsUrl,
      ),
      (
        icon: Icons.phone_rounded,
        title: context.tr('অফিস (মোবাইল)', 'Office (mobile)'),
        value:
            bn ? toBnDigits(CollegeInfo.phoneOffice) : CollegeInfo.phoneOffice,
        action: Icons.call_rounded,
        url: 'tel:${CollegeInfo.phoneOffice}',
      ),
      (
        icon: Icons.phone_android_rounded,
        title: context.tr('বিকল্প নম্বর', 'Alternate number'),
        value: bn ? toBnDigits(CollegeInfo.phoneAlt) : CollegeInfo.phoneAlt,
        action: Icons.call_rounded,
        url: 'tel:${CollegeInfo.phoneAlt}',
      ),
      if (CollegeInfo.website != null)
        (
          icon: Icons.language_rounded,
          title: context.tr('ওয়েবসাইট', 'Website'),
          value: CollegeInfo.website!,
          action: Icons.open_in_new_rounded,
          url: CollegeInfo.website!,
        ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('যোগাযোগ', 'Contact'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          for (final i in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  leading: CircleAvatar(
                    backgroundColor: AppColors.sky,
                    child: Icon(i.icon, color: AppColors.primary),
                  ),
                  title: Text(i.title,
                      style: const TextStyle(
                          fontSize: 13.5, color: AppColors.textSecondary)),
                  subtitle: Text(i.value,
                      style: const TextStyle(
                          fontSize: 16.5,
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600)),
                  trailing: IconButton.filledTonal(
                    icon: Icon(i.action),
                    onPressed: () => openLink(context, i.url),
                  ),
                  onTap: () => openLink(context, i.url),
                ),
              ),
            ),
          const SizedBox(height: 6),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () => openLink(context, CollegeInfo.mapsUrl),
            icon: const Icon(Icons.directions_rounded),
            label: Text(context.tr('ম্যাপে কলেজ দেখুন', 'View college on map'),
                style: const TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
  }
}
