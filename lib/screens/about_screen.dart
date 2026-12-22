import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/college_info.dart';
import '../core/language.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key, this.scrollToDepartments = false});

  final bool scrollToDepartments;

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  final _departmentsKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.scrollToDepartments) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _departmentsKey.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(ctx,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOut);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bn = context.isBn;
    final lang = context.lang;
    return Scaffold(
      appBar:
          AppBar(title: Text(context.tr('কলেজ পরিচিতি', 'About the College'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: AppColors.headerGradient,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle),
                    child: Image.asset('assets/images/logo.png'),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bn ? CollegeInfo.nameBn : CollegeInfo.nameEn,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          bn
                              ? 'স্থাপিত: ${CollegeInfo.establishedDateBn}'
                              : 'Established: ${CollegeInfo.establishedDateEn}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Stat(
                      label: 'EIIN',
                      value: formatNumber(int.parse(CollegeInfo.eiin), lang)),
                  const SizedBox(width: 10),
                  _Stat(
                    label: context.tr(
                        'জাতীয় বিশ্ববিদ্যালয় কোড', 'NU College Code'),
                    value: formatNumber(
                        int.parse(CollegeInfo.nuCollegeCode), lang),
                  ),
                  const SizedBox(width: 10),
                  _Stat(
                      label: context.tr('বোর্ড', 'Board'),
                      value: context.tr('ঢাকা', 'Dhaka')),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _Section(
              icon: Icons.history_edu_rounded,
              title: context.tr('ইতিহাস', 'History'),
              child: Text(
                bn ? CollegeInfo.historyBn : CollegeInfo.historyEn,
                style: const TextStyle(fontSize: 16, height: 1.65),
              ),
            ),
            const SizedBox(height: 12),
            _Section(
              key: _departmentsKey,
              icon: Icons.menu_book_rounded,
              title: context.tr('শিক্ষা কার্যক্রম', 'Academic Programmes'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SubHeading(context.tr('উচ্চ মাধ্যমিক (ইন্টারমিডিয়েট)',
                      'Higher Secondary (Intermediate)')),
                  for (final g in CollegeInfo.hscGroups)
                    _Bullet(
                      bn
                          ? '${g.bn} — ${toBnDigits('${g.seats}')} আসন'
                          : '${g.en} — ${g.seats} seats',
                    ),
                  const SizedBox(height: 10),
                  _SubHeading(context.tr(
                      'স্নাতক (সম্মান) — অনার্স', 'Bachelor (Honours)')),
                  for (final s in bn
                      ? CollegeInfo.honoursSubjectsBn
                      : CollegeInfo.honoursSubjectsEn)
                    _Bullet(s),
                  const SizedBox(height: 10),
                  _SubHeading(context.tr(
                      'স্নাতক (পাস) — ডিগ্রি', 'Bachelor (Pass) — Degree')),
                  for (final s in bn
                      ? CollegeInfo.degreeProgramsBn
                      : CollegeInfo.degreeProgramsEn)
                    _Bullet(s),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(value,
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary)),
              const SizedBox(height: 2),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
        ),
      );
}

class _Section extends StatelessWidget {
  const _Section(
      {super.key,
      required this.icon,
      required this.title,
      required this.child});
  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(icon, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(title,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 10),
              child,
            ],
          ),
        ),
      );
}

class _SubHeading extends StatelessWidget {
  const _SubHeading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(text,
            style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
                fontSize: 15.5)),
      );
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(
            padding: EdgeInsets.only(top: 8, right: 8, left: 4),
            child: CircleAvatar(
                radius: 3, backgroundColor: AppColors.primaryLight),
          ),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 15.5))),
        ]),
      );
}
