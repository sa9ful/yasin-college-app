import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/language.dart';
import '../../data/suggestion_service.dart';
import '../suggest/suggest_screen.dart' show SuggestionBadge;

/// Super Admin: review, approve, mark or delete suggestions.
class SuggestionsAdminScreen extends StatefulWidget {
  const SuggestionsAdminScreen({super.key});

  @override
  State<SuggestionsAdminScreen> createState() => _SuggestionsAdminScreenState();
}

class _SuggestionsAdminScreenState extends State<SuggestionsAdminScreen> {
  bool _pending = true;
  late Future<List<Suggestion>> _f = SuggestionService.all(pending: true);

  void _reload() =>
      setState(() => _f = SuggestionService.all(pending: _pending));

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      _reload();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              context.tr('হয়নি, আবার চেষ্টা করুন।', 'Failed, try again.'))));
    }
  }

  Future<void> _delete(Suggestion s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title:
            Text(ctx.tr('পরামর্শটি মুছে ফেলবেন?', 'Delete this suggestion?')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.tr('না', 'No'))),
          FilledButton(
              style:
                  FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ctx.tr('মুছুন', 'Delete'))),
        ],
      ),
    );
    if (ok == true) await _run(() => SuggestionService.delete(s.id));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('পরামর্শ রিভিউ', 'Review suggestions')),
        actions: [
          IconButton(
              tooltip: context.tr('আবার দেখুন', 'Refresh'),
              onPressed: _reload,
              icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: SegmentedButton<bool>(
            segments: [
              ButtonSegment(
                  value: true,
                  icon: const Icon(Icons.hourglass_top_rounded),
                  label: Text(context.tr('রিভিউয়ের অপেক্ষায়', 'Pending'))),
              ButtonSegment(
                  value: false,
                  icon: const Icon(Icons.verified_rounded),
                  label: Text(context.tr('অনুমোদিত', 'Approved'))),
            ],
            selected: {_pending},
            onSelectionChanged: (v) {
              _pending = v.first;
              _reload();
            },
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Suggestion>>(
            future: _f,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return Center(
                    child: Text(context.tr('আনা যায়নি', 'Could not load')));
              }
              final list = snap.data!;
              if (list.isEmpty) {
                return Center(
                    child: Text(
                        context.tr('কোনো পরামর্শ নেই', 'No suggestions'),
                        style:
                            const TextStyle(color: AppColors.textSecondary)));
              }
              return RefreshIndicator(
                onRefresh: () async => _reload(),
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: list.length,
                  itemBuilder: (_, i) => _card(list[i]),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }

  Widget _card(Suggestion s) {
    final who = switch (s.who) {
      'student' => context.tr('শিক্ষার্থী', 'Student'),
      'teacher' => context.tr('শিক্ষক', 'Teacher'),
      _ => context.tr('অন্যান্য', 'Other'),
    };
    final by = s.name.isEmpty ? context.tr('নাম দেয়নি', 'No name') : s.name;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 4, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Text(
                    '$by · $who'
                    '${s.createdAt == null ? '' : ' · ${formatDate(s.createdAt!, context.lang)}'}',
                    style: const TextStyle(
                        fontSize: 12.5, color: AppColors.textSecondary)),
              ),
              // Right-side tick: the writer sees this in "My suggestions".
              PopupMenuButton<String>(
                tooltip: context.tr('টিক দিন', 'Mark'),
                onSelected: (m) =>
                    _run(() => SuggestionService.setMark(s.id, m)),
                itemBuilder: (ctx) => [
                  PopupMenuItem(
                      value: 'done',
                      child: ListTile(
                          leading: const Icon(Icons.check_circle_rounded,
                              color: Color(0xFF169B47)),
                          title: Text(ctx.tr('কাজ হয়েছে', 'Done')))),
                  PopupMenuItem(
                      value: 'consider',
                      child: ListTile(
                          leading: const Icon(Icons.schedule_rounded,
                              color: Color(0xFFD9822B)),
                          title: Text(ctx.tr(
                              'সামনে বিবেচনা করা হবে', 'Will consider')))),
                  PopupMenuItem(
                      value: '',
                      child: ListTile(
                          leading: const Icon(Icons.remove_circle_outline),
                          title: Text(ctx.tr('টিক সরান', 'Clear mark')))),
                ],
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    s.mark == 'done'
                        ? Icons.check_circle_rounded
                        : s.mark == 'consider'
                            ? Icons.schedule_rounded
                            : Icons.check_circle_outline_rounded,
                    size: 30,
                    color: s.mark == 'done'
                        ? const Color(0xFF169B47)
                        : s.mark == 'consider'
                            ? const Color(0xFFD9822B)
                            : AppColors.textSecondary,
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(s.text, style: const TextStyle(fontSize: 15)),
            ),
            const SizedBox(height: 6),
            Row(children: [
              SuggestionBadge(s: s),
              const Spacer(),
              if (s.status == 'pending')
                TextButton.icon(
                  onPressed: () => _run(() => SuggestionService.approve(s.id)),
                  icon: const Icon(Icons.verified_rounded),
                  label: Text(context.tr('অনুমোদন', 'Approve')),
                ),
              IconButton(
                tooltip: context.tr('মুছুন', 'Delete'),
                onPressed: () => _delete(s),
                icon: Icon(Icons.delete_outline_rounded,
                    color: Colors.red.shade700),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
