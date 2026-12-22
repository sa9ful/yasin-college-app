import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/language.dart';
import '../../data/suggestion_service.dart';

/// "Give a suggestion": a private box, plus the writer's own list.
class SuggestScreen extends StatefulWidget {
  const SuggestScreen({super.key});

  @override
  State<SuggestScreen> createState() => _SuggestScreenState();
}

class _SuggestScreenState extends State<SuggestScreen> {
  final _text = TextEditingController();
  final _name = TextEditingController();
  String _who = 'student';
  bool _sending = false;
  late Future<List<Suggestion>> _mine = SuggestionService.mine();

  @override
  void dispose() {
    _text.dispose();
    _name.dispose();
    super.dispose();
  }

  void _snack(String msg, {bool bad = false}) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(msg),
          backgroundColor: bad ? Colors.red.shade700 : null));

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.length < 5) {
      _snack(
          context.tr('অনুগ্রহ করে আরেকটু লিখুন।', 'Please write a bit more.'),
          bad: true);
      return;
    }
    if (ProfanityFilter.isRude(text) || ProfanityFilter.isRude(_name.text)) {
      _snack(
          context.tr('অশালীন শব্দ থাকায় পাঠানো যায়নি। ভদ্র ভাষায় লিখুন।',
              'Not sent: please remove rude words.'),
          bad: true);
      return;
    }
    final wait = await SuggestionService.waitSeconds();
    if (!mounted) return;
    if (wait > 0) {
      _snack(context.tr('একটু পরে আবার পাঠান ($wait সেকেন্ড)।',
          'Please wait $wait seconds before sending again.'));
      return;
    }
    setState(() => _sending = true);
    try {
      await SuggestionService.send(text: text, name: _name.text, who: _who);
      if (!mounted) return;
      _text.clear();
      FocusScope.of(context).unfocus();
      setState(() => _mine = SuggestionService.mine());
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.check_circle_rounded,
              color: Color(0xFF169B47), size: 52),
          title: Text(ctx.tr('ধন্যবাদ!', 'Thank you!')),
          content: Text(ctx.tr(
              'আপনার পরামর্শ পাঠানো হয়েছে। সুপার অ্যাডমিন দেখে মূল্যায়ন করবেন। নিচে "আমার পরামর্শ" অংশে ফলাফল দেখতে পাবেন।',
              'Your suggestion was sent. The Super Admin will review it. See the result below under "My suggestions".')),
          actions: [
            FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(ctx.tr('ঠিক আছে', 'OK'))),
          ],
        ),
      );
    } catch (_) {
      if (mounted) {
        _snack(
            context.tr('পাঠানো যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।',
                'Could not send. Check the internet and try again.'),
            bad: true);
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('পরামর্শ দিন', 'Suggestions'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: AppColors.sky,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                const Icon(Icons.lock_rounded, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(context.tr(
                      'অ্যাপটি আরও ভালো করতে আপনার মতামত লিখুন। আপনার লেখা ও নাম অন্য কেউ দেখতে পাবে না, শুধু সুপার অ্যাডমিন দেখবেন।',
                      'Tell us how to make the app better. Only the Super Admin can see what you write and your name.')),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          Text(context.tr('আপনি কে?', 'You are'),
              style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(spacing: 8, children: [
            for (final w in const ['student', 'teacher', 'other'])
              ChoiceChip(
                label: Text(_whoLabel(context, w),
                    style: TextStyle(
                        color: _who == w ? Colors.white : AppColors.primaryDark,
                        fontWeight: FontWeight.w600)),
                selected: _who == w,
                onSelected: (_) => setState(() => _who = w),
              ),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            maxLength: 60,
            decoration: InputDecoration(
              labelText: context.tr(
                  'আপনার নাম (না দিলেও চলবে)', 'Your name (optional)'),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _text,
            minLines: 5,
            maxLines: 10,
            maxLength: SuggestionService.maxLength,
            decoration: InputDecoration(
              labelText: context.tr('আপনার পরামর্শ', 'Your suggestion'),
              hintText: context.tr('অ্যাপে কী যোগ করা বা ঠিক করা দরকার?',
                  'What should be added or fixed?'),
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _sending ? null : _send,
            icon: _sending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.send_rounded),
            label: Text(context.tr('পাঠান', 'Send')),
          ),
          const SizedBox(height: 26),
          Row(children: [
            const Icon(Icons.history_rounded, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(context.tr('আমার পরামর্শ', 'My suggestions'),
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const Spacer(),
            IconButton(
              tooltip: context.tr('আবার দেখুন', 'Refresh'),
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () => setState(() => _mine = SuggestionService.mine()),
            ),
          ]),
          FutureBuilder<List<Suggestion>>(
            future: _mine,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: CircularProgressIndicator()));
              }
              final list = snap.data ?? const <Suggestion>[];
              if (snap.hasError || list.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                      snap.hasError
                          ? context.tr('দেখা যায়নি, ইন্টারনেট দেখুন।',
                              'Could not load. Check the internet.')
                          : context.tr('এখনও কোনো পরামর্শ পাঠাননি।',
                              'You have not sent any yet.'),
                      style: const TextStyle(color: AppColors.textSecondary)),
                );
              }
              return Column(children: [for (final s in list) _MineCard(s: s)]);
            },
          ),
        ],
      ),
    );
  }
}

String _whoLabel(BuildContext c, String w) => switch (w) {
      'student' => c.tr('শিক্ষার্থী', 'Student'),
      'teacher' => c.tr('শিক্ষক', 'Teacher'),
      _ => c.tr('অন্যান্য', 'Other'),
    };

/// Status badge shared by the writer's list and the admin screen.
class SuggestionBadge extends StatelessWidget {
  const SuggestionBadge({super.key, required this.s});
  final Suggestion s;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color, String label) = switch (s.mark) {
      'done' => (
          Icons.check_circle_rounded,
          const Color(0xFF169B47),
          context.tr('কাজ হয়েছে', 'Done')
        ),
      'consider' => (
          Icons.schedule_rounded,
          const Color(0xFFD9822B),
          context.tr('সামনে বিবেচনা করা হবে', 'Will consider')
        ),
      _ => s.status == 'approved'
          ? (
              Icons.verified_rounded,
              AppColors.primary,
              context.tr('দেখা হয়েছে', 'Reviewed')
            )
          : (
              Icons.hourglass_top_rounded,
              AppColors.textSecondary,
              context.tr('রিভিউয়ের অপেক্ষায়', 'Under review')
            ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(label,
            style: TextStyle(
                fontSize: 12.5, color: color, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _MineCard extends StatelessWidget {
  const _MineCard({required this.s});
  final Suggestion s;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.text),
                  if (s.createdAt != null) ...[
                    const SizedBox(height: 6),
                    Text(formatDate(s.createdAt!, context.lang),
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            SuggestionBadge(s: s),
          ]),
        ),
      );
}
