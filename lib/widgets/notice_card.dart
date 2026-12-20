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

class NoticeCard extends StatelessWidget {
  const NoticeCard({super.key, required this.notice, required this.onTap});

  final Notice notice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bn = context.isBn;
    final accent = CategoryChip.colorFor(notice.category);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                  width: 4, color: notice.pinned ? AppColors.pinned : accent),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CategoryChip(notice.category),
                          const SizedBox(width: 6),
                          if (notice.kind != NoticeKind.notice) ...[
                            Flexible(
                              child: Text(
                                context.tr(notice.kind.bn, notice.kind.en),
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary),
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          if (notice.isNew()) const NewBadge(),
                          const Spacer(),
                          if (notice.pinned)
                            const Icon(Icons.push_pin_rounded,
                                size: 18, color: AppColors.pinned),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        notice.title(bn),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded,
                              size: 14, color: AppColors.textSecondary),
                          const SizedBox(width: 5),
                          Text(
                            formatDate(notice.publishedAt, context.lang),
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.textSecondary),
                          ),
                          const Spacer(),
                          if (notice.attachments.isNotEmpty) ...[
                            const Icon(Icons.attach_file_rounded,
                                size: 16, color: AppColors.textSecondary),
                            Text(
                              formatNumber(
                                  notice.attachments.length, context.lang),
                              style: const TextStyle(
                                  fontSize: 13, color: AppColors.textSecondary),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
