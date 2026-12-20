import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/language.dart';
import '../data/repositories.dart';
import '../models/notice.dart';
import '../widgets/notice_card.dart';
import 'notice_detail_screen.dart';

/// Notice board with category tabs (All / Intermediate / Honours / Degree)
/// and search.
class NoticesScreen extends StatefulWidget {
  const NoticesScreen(
      {super.key, this.initialCategory, this.kind = NoticeKind.notice});

  /// Ordinary notices, or one of the Student Corner lists.
  final NoticeKind kind;

  final NoticeCategory? initialCategory;

  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen>
    with SingleTickerProviderStateMixin {
  static const _tabs = <NoticeCategory?>[null, ...NoticeCategory.values];

  late final TabController _tabController = TabController(
    length: _tabs.length,
    vsync: this,
    initialIndex: _tabs.indexOf(widget.initialCategory),
  );
  late final Stream<List<Notice>> _stream = noticeRepository.watchNotices();
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.kind == NoticeKind.notice
            ? context.tr('নোটিশ বোর্ড', 'Notice Board')
            : context.tr(widget.kind.bn, widget.kind.en)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(116),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: context.tr('খুঁজুন…', 'Search…'),
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                ),
              ),
              TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                labelColor: Colors.white,
                unselectedLabelColor: AppColors.primaryDark,
                labelStyle: Theme.of(context)
                    .textTheme
                    .titleSmall!
                    .copyWith(fontSize: 15, fontWeight: FontWeight.w700),
                unselectedLabelStyle: Theme.of(context)
                    .textTheme
                    .titleSmall!
                    .copyWith(fontSize: 15),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                labelPadding: const EdgeInsets.symmetric(horizontal: 18),
                splashBorderRadius: BorderRadius.circular(20),
                tabs: [
                  for (final c in _tabs)
                    Tab(
                      height: 36,
                      text: c == null
                          ? context.tr('সব', 'All')
                          : context.tr(c.bn, c.en),
                    ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
      body: StreamBuilder<List<Notice>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return _Message(
              icon: Icons.cloud_off_rounded,
              text:
                  context.tr('নোটিশ লোড করা যায়নি', 'Could not load notices'),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snap.data!;
          return TabBarView(
            controller: _tabController,
            children: [
              for (final c in _tabs)
                _NoticeList(
                  notices: all
                      .where((n) => n.kind == widget.kind)
                      .where((n) => c == null || n.category == c)
                      .where((n) => n.matches(_query))
                      .toList(),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _NoticeList extends StatelessWidget {
  const _NoticeList({required this.notices});
  final List<Notice> notices;

  @override
  Widget build(BuildContext context) {
    if (notices.isEmpty) {
      return _Message(
        icon: Icons.inbox_rounded,
        text: context.tr('কোনো নোটিশ পাওয়া যায়নি', 'No notices found'),
      );
    }
    return RefreshIndicator(
      onRefresh: () => noticeRepository.refresh(force: true),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: notices.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) => TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 300 + 60 * i.clamp(0, 8)),
          curve: Curves.easeOutCubic,
          builder: (_, v, child) => Opacity(
            opacity: v,
            child: Transform.translate(
                offset: Offset(0, 16 * (1 - v)), child: child),
          ),
          child: NoticeCard(
            notice: notices[i],
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => NoticeDetailScreen(notice: notices[i]),
            )),
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: AppColors.primaryLight),
            const SizedBox(height: 10),
            Text(text,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 16)),
          ],
        ),
      );
}
