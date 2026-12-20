import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/language.dart';
import '../core/links.dart';
import '../models/notice.dart';
import '../widgets/notice_card.dart';

class NoticeDetailScreen extends StatelessWidget {
  const NoticeDetailScreen({super.key, required this.notice});

  final Notice notice;

  @override
  Widget build(BuildContext context) {
    final bn = context.isBn;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('নোটিশ', 'Notice'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      CategoryChip(notice.category),
                      if (notice.isNew()) const NewBadge(),
                      if (notice.pinned)
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.push_pin_rounded,
                              size: 16, color: AppColors.pinned),
                          Text(
                            context.tr('পিন করা', 'Pinned'),
                            style: const TextStyle(
                                color: AppColors.pinned, fontSize: 13),
                          ),
                        ]),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SelectableText(
                    notice.title(bn),
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(children: [
                    const Icon(Icons.calendar_today_rounded,
                        size: 15, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Text(
                      formatDate(notice.publishedAt, context.lang),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ]),
                  const Divider(height: 28, color: AppColors.border),
                  SelectableText(
                    notice.body(bn),
                    style: const TextStyle(fontSize: 16.5, height: 1.65),
                  ),
                ],
              ),
            ),
          ),
          if (notice.attachments.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              context.tr('সংযুক্তি', 'Attachments'),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            for (final a in notice.attachments)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.sky,
                      child: Icon(
                        switch (a.type) {
                          AttachmentType.pdf => Icons.picture_as_pdf_rounded,
                          AttachmentType.image => Icons.image_rounded,
                          AttachmentType.document => Icons.description_rounded,
                          AttachmentType.link => Icons.link_rounded,
                        },
                        color: a.type == AttachmentType.pdf
                            ? const Color(0xFFD93F3F)
                            : AppColors.primary,
                      ),
                    ),
                    title: Text(a.name),
                    subtitle: Text(switch (a.type) {
                      AttachmentType.pdf => 'PDF',
                      AttachmentType.image => context.tr('ছবি', 'Image'),
                      AttachmentType.document =>
                        context.tr('ডকুমেন্ট', 'Document'),
                      AttachmentType.link => context.tr('লিংক', 'Link'),
                    }),
                    trailing: const Icon(Icons.open_in_new_rounded,
                        color: AppColors.primary),
                    onTap: () {
                      if (a.url.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(context.tr(
                            'এটি নমুনা নোটিশ, আসল ফাইল যুক্ত হলে খুলবে',
                            'Sample notice: the real file will open once added',
                          )),
                        ));
                      } else {
                        openLink(context, a.url);
                      }
                    },
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
