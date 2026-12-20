import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/language.dart';
import '../core/links.dart';

class LinksScreen extends StatelessWidget {
  const LinksScreen({super.key, this.groups = allLinkGroups});

  final List<LinkGroup> groups;

  @override
  Widget build(BuildContext context) {
    final title = groups.length == 1
        ? context.tr(groups.first.bn, groups.first.en)
        : context.tr('গুরুত্বপূর্ণ লিংক', 'Important Links');
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          for (final g in groups) ...[
            if (groups.length > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                child: Text(
                  context.tr(g.bn, g.en),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            for (final l in g.links)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    leading: CircleAvatar(
                      backgroundColor: AppColors.sky,
                      child: Icon(l.icon, color: AppColors.primary),
                    ),
                    title: Text(context.tr(l.bn, l.en),
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      Uri.parse(l.url).host,
                      style: const TextStyle(fontFamily: 'Carlito'),
                    ),
                    trailing: const Icon(Icons.open_in_new_rounded,
                        color: AppColors.primary),
                    onTap: () => openLink(context, l.url),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
