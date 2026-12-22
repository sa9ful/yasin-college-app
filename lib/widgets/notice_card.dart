import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/language.dart';
import '../models/notice.dart';

class CategoryChip extends StatelessWidget {
  const CategoryChip(this.category, {super.key});
  final NoticeCategory category;

  static Color colorFor(NoticeCategory c) => switch (c) {
        NoticeCategory.intermediate => AppColors.primary,
        NoticeCategory.honours => const Color(0xFF7A55C9),
        NoticeCategory.degree => AppColors.logoGreen,
      };

  @override
  Widget build(BuildContext context) {
    final color = colorFor(category);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        context.tr(category.bn, category.en),
        style: TextStyle(
            fontSize: 12.5, color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class NewBadge extends StatelessWidget {
  const NewBadge({super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: AppColors.newBadge,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          context.tr('নতুন', 'NEW'),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.color, this.icon, this.bg});
  final String text;
  final Color color;
  final Color? bg;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: bg ?? color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 4),
          ],
          Text(text,
              style: TextStyle(
                  fontSize: 12.5, color: color, fontWeight: FontWeight.w700)),
        ]),
      );
}

/// Notice card: section and file-type pills, date, bold title, a short
/// summary, attachment count and a "দেখুন" button.
class NoticeCard extends StatelessWidget {
  const NoticeCard({super.key, required this.notice, required this.onTap});

  final Notice notice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bn = context.isBn;
    final body = (bn ? notice.bodyBn : notice.bodyEn).trim().isNotEmpty
        ? (bn ? notice.bodyBn : notice.bodyEn).trim()
        : notice.bodyBn.trim();
    final types = notice.attachments.map((a) => a.type).toSet();
    final n = notice.attachments.length;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDF0F5)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  _Pill(
                    text: context.tr(notice.category.bn, notice.category.en),
                    icon: Icons.public_rounded,
                    color: const Color(0xFF5B6472),
                    bg: const Color(0xFFF0F2F6),
                  ),
                  const SizedBox(width: 6),
                  if (types.contains(AttachmentType.pdf))
                    const _Pill(text: 'PDF', color: Color(0xFFE5484D))
                  else if (types.contains(AttachmentType.image))
                    _Pill(
                        text: context.tr('ছবি', 'IMG'),
                        color: const Color(0xFF0F9D8A))
                  else if (types.contains(AttachmentType.document))
                    const _Pill(text: 'DOC', color: AppColors.primary),
                  if (notice.isNew()) ...[
                    const SizedBox(width: 6),
                    const NewBadge(),
                  ],
                  if (notice.pinned) ...[
                    const SizedBox(width: 6),
                    const Icon(Icons.push_pin_rounded,
                        size: 17, color: AppColors.pinned),
                  ],
                  const Spacer(),
                  const Icon(Icons.schedule_rounded,
                      size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text(formatDate(notice.publishedAt, context.lang),
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textSecondary)),
                ]),
                const SizedBox(height: 12),
                Text(
                  notice.title(bn),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    height: 1.35,
                    color: Color(0xFF1B2230),
                  ),
                ),
                if (body.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14.5,
                          color: AppColors.textSecondary,
                          height: 1.4)),
                ],
                const SizedBox(height: 12),
                Row(children: [
                  if (n > 0)
                    _Pill(
                      text: context.tr(
                          '${formatNumber(n, context.lang)}টি সংযুক্তি',
                          '$n attachment${n > 1 ? 's' : ''}'),
                      icon: Icons.attach_file_rounded,
                      color: const Color(0xFF5B6472),
                      bg: const Color(0xFFF0F2F6),
                    ),
                  const Spacer(),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      minimumSize: Size.zero,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: onTap,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: Text(context.tr('দেখুন', 'View')),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
