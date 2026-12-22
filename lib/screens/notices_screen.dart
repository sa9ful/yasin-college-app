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

  bool _searching = false;
  bool _newestFirst = true;

  @override
  Widget build(BuildContext context) {
    final title = widget.kind == NoticeKind.notice
        ? context.tr('নোটিশ', 'Notices')
        : context.tr(widget.kind.bn, widget.kind.en);
    return Scaffold(
      backgroundColor: AppColors.primary,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        titleTextStyle: Theme.of(context)
            .appBarTheme
            .titleTextStyle
            ?.copyWith(color: Colors.white),
        title: _searching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (v) => setState(() => _query = v),
                style: const TextStyle(color: Colors.white, fontSize: 17),
                cursorColor: Colors.white,
                decoration: InputDecoration(
                  hintText: context.tr('খুঁজুন…', 'Search…'),
                  hintStyle: const TextStyle(color: Colors.white70),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                ),
              )
            : Text(title),
        actions: [
          IconButton(
            tooltip: context.tr('খুঁজুন', 'Search'),
            icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded),
            onPressed: () => setState(() {
              _searching = !_searching;
              if (!_searching) {
                _searchController.clear();
                _query = '';
              }
            }),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFF7F9FC),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        clipBehavior: Clip.antiAlias,
        child: StreamBuilder<List<Notice>>(
          stream: _stream,
          builder: (context, snap) {
            if (snap.hasError) {
              return _Message(
                icon: Icons.cloud_off_rounded,
                text: context.tr(
                    'নোটিশ লোড করা যায়নি', 'Could not load notices'),
              );
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final all = snap.data!.where((n) => n.kind == widget.kind).toList();
            return Column(children: [
              const SizedBox(height: 12),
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
                    .copyWith(fontSize: 14.5, fontWeight: FontWeight.w700),
                unselectedLabelStyle: Theme.of(context)
                    .textTheme
                    .titleSmall!
                    .copyWith(fontSize: 14.5),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                labelPadding: const EdgeInsets.symmetric(horizontal: 16),
                splashBorderRadius: BorderRadius.circular(20),
                tabs: [
                  for (final c in _tabs)
                    Tab(
                      height: 34,
                      text: c == null
                          ? context.tr('সব', 'All')
                          : context.tr(c.bn, c.en),
                    ),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    for (final c in _tabs)
                      _NoticeList(
                        total: all.length,
                        newestFirst: _newestFirst,
                        onSort: (v) => setState(() => _newestFirst = v),
                        notices: sortNotices(all
                            .where((n) => c == null || n.category == c)
                            .where((n) => n.matches(_query))).let(_newestFirst),
                      ),
                  ],
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }
}

extension on List<Notice> {
  /// Pinned first, then by date in the chosen order.
  List<Notice> let(bool newestFirst) {
    if (newestFirst) return this;
    final pinned = where((n) => n.pinned).toList();
    final rest = where((n) => !n.pinned).toList()
      ..sort((a, b) => a.publishedAt.compareTo(b.publishedAt));
    return [...pinned, ...rest];
  }
}

class _NoticeList extends StatelessWidget {
  const _NoticeList({
    required this.notices,
    required this.total,
    required this.newestFirst,
    required this.onSort,
  });
  final List<Notice> notices;
  final int total;
  final bool newestFirst;
  final ValueChanged<bool> onSort;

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
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: notices.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (context, j) {
          if (j == 0) return _header(context);
          final i = j - 1;
          return TweenAnimationBuilder<double>(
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
          );
        },
      ),
    );
  }

  Widget _header(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(children: [
          Expanded(
            child: Text(
              context.tr(
                  '${formatNumber(total, context.lang)}টির মধ্যে ${formatNumber(notices.length, context.lang)}টি নোটিশ',
                  '${notices.length} of $total notices'),
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF5B6472)),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFE1E6EE)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<bool>(
                value: newestFirst,
                isDense: true,
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium!
                    .copyWith(fontSize: 13.5, color: const Color(0xFF1B2230)),
                borderRadius: BorderRadius.circular(10),
                items: [
                  DropdownMenuItem(
                      value: true,
                      child: Row(children: [
                        const Icon(Icons.tune_rounded, size: 17),
                        const SizedBox(width: 6),
                        Text(context.tr('নতুনগুলো আগে', 'Newest first')),
                      ])),
                  DropdownMenuItem(
                      value: false,
                      child: Row(children: [
                        const Icon(Icons.tune_rounded, size: 17),
                        const SizedBox(width: 6),
                        Text(context.tr('পুরনোগুলো আগে', 'Oldest first')),
                      ])),
                ],
                onChanged: (v) => onSort(v ?? true),
              ),
            ),
          ),
        ]),
      );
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
