import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/language.dart';
import '../../data/firestore_notice_repository.dart';
import '../../data/repositories.dart';
import '../../models/notice.dart';
import '../../widgets/notice_card.dart';

/// Super Admin: pick a date range (and section), tick notices, delete them
/// together with their files. The list comes from the phone's copy, so
/// browsing costs no database reads.
class DeleteNoticesScreen extends StatefulWidget {
  const DeleteNoticesScreen({super.key});

  @override
  State<DeleteNoticesScreen> createState() => _DeleteNoticesScreenState();
}

class _DeleteNoticesScreenState extends State<DeleteNoticesScreen> {
  late DateTime _from = DateTime(DateTime.now().year - 1, 1, 1);
  late DateTime _to = DateTime.now();
  NoticeCategory? _category;
  final _selected = <String>{};
  bool _busy = false;
  late Stream<List<Notice>> _stream = noticeRepository.watchNotices();

  List<Notice> _filter(List<Notice> all) {
    final end = DateTime(_to.year, _to.month, _to.day, 23, 59, 59);
    return all
        .where((n) =>
            !n.publishedAt.isBefore(_from) &&
            !n.publishedAt.isAfter(end) &&
            (_category == null || n.category == _category))
        .toList()
      ..sort((a, b) => a.publishedAt.compareTo(b.publishedAt));
  }

  Future<void> _pick(bool from) async {
    final d = await showDatePicker(
      context: context,
      initialDate: from ? _from : _to,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 366)),
    );
    if (d == null) return;
    setState(() {
      if (from) {
        _from = d;
      } else {
        _to = d;
      }
      _selected.clear();
    });
  }

  Future<void> _delete(int count) async {
    final bn = context.isBn;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(bn
            ? '${toBnDigits('$count')}টি নোটিশ মুছবেন?'
            : 'Delete $count notices?'),
        content: Text(bn
            ? 'নোটিশ আর তার সব ফাইল মুছে যাবে। এটা আর ফেরত আনা যাবে না।'
            : 'The notices and all their files will be deleted. This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(bn ? 'বাতিল' : 'Cancel')),
          FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFD93B3B)),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(bn ? 'মুছে ফেলুন' : 'Delete')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      final repo = noticeRepository;
      if (repo is FirestoreNoticeRepository) {
        await repo.deleteMany(_selected.toList());
      } else {
        for (final id in _selected) {
          await repo.delete(id);
        }
      }
      messenger.showSnackBar(SnackBar(
          content: Text(bn
              ? '${toBnDigits('$count')}টি নোটিশ মুছে ফেলা হয়েছে'
              : '$count notices deleted')));
      setState(() {
        _selected.clear();
        _stream = noticeRepository.watchNotices();
      });
    } catch (_) {
      messenger.showSnackBar(SnackBar(
          content: Text(bn
              ? 'মোছা যায়নি, আবার চেষ্টা করুন'
              : 'Could not delete, try again')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return Scaffold(
      appBar: AppBar(
          title: Text(context.tr('পুরনো নোটিশ মুছুন', 'Delete old notices'))),
      body: StreamBuilder<List<Notice>>(
        stream: _stream,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final list = _filter(snap.data!);
          _selected.removeWhere((id) => !list.any((n) => n.id == id));
          final allOn = list.isNotEmpty && _selected.length == list.length;
          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(children: [
                Expanded(
                  child: _DateBox(
                      label: context.tr('শুরু', 'From'),
                      value: formatDate(_from, lang),
                      onTap: () => _pick(true)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DateBox(
                      label: context.tr('শেষ', 'To'),
                      value: formatDate(_to, lang),
                      onTap: () => _pick(false)),
                ),
              ]),
            ),
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                children: [
                  for (final c in <NoticeCategory?>[
                    null,
                    ...NoticeCategory.values
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(c == null
                            ? context.tr('সব বিভাগ', 'All sections')
                            : context.tr(c.bn, c.en)),
                        selected: _category == c,
                        onSelected: (_) => setState(() {
                          _category = c;
                          _selected.clear();
                        }),
                      ),
                    ),
                ],
              ),
            ),
            CheckboxListTile(
              controlAffinity: ListTileControlAffinity.leading,
              value: allOn,
              onChanged: list.isEmpty
                  ? null
                  : (v) => setState(() {
                        _selected.clear();
                        if (v == true) _selected.addAll(list.map((n) => n.id));
                      }),
              title: Text(lang == AppLang.bn
                  ? 'সব বেছে নিন (${toBnDigits('${list.length}')}টি নোটিশ)'
                  : 'Select all (${list.length} notices)'),
            ),
            const Divider(height: 1),
            Expanded(
              child: list.isEmpty
                  ? Center(
                      child: Text(
                          context.tr('এই সময়ে কোনো নোটিশ নেই',
                              'No notices in this period'),
                          style:
                              const TextStyle(color: AppColors.textSecondary)))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(8, 8, 16, 100),
                      itemCount: list.length,
                      itemBuilder: (context, i) {
                        final n = list[i];
                        final on = _selected.contains(n.id);
                        return Row(children: [
                          Checkbox(
                            value: on,
                            onChanged: (v) => setState(() => v == true
                                ? _selected.add(n.id)
                                : _selected.remove(n.id)),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: NoticeCard(
                                notice: n,
                                onTap: () => setState(() => on
                                    ? _selected.remove(n.id)
                                    : _selected.add(n.id)),
                              ),
                            ),
                          ),
                        ]);
                      },
                    ),
            ),
          ]);
        },
      ),
      floatingActionButton: _selected.isEmpty
          ? null
          : FloatingActionButton.extended(
              backgroundColor: const Color(0xFFD93B3B),
              foregroundColor: Colors.white,
              onPressed: _busy ? null : () => _delete(_selected.length),
              icon: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white))
                  : const Icon(Icons.delete_rounded),
              label: Text(lang == AppLang.bn
                  ? '${toBnDigits('${_selected.length}')}টি মুছুন'
                  : 'Delete ${_selected.length}'),
            ),
    );
  }
}

class _DateBox extends StatelessWidget {
  const _DateBox(
      {required this.label, required this.value, required this.onTap});
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            suffixIcon: const Icon(Icons.calendar_month_rounded),
          ),
          child: Text(value),
        ),
      );
}
