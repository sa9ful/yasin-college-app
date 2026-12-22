import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/language.dart';
import '../core/links.dart';
import '../models/notice.dart';
import 'cv/cv_form_screen.dart';
import 'links_screen.dart';
import 'notices_screen.dart';

class _Item {
  const _Item(this.bn, this.en, this.subBn, this.subEn, this.icon, this.color,
      this.page);
  final String bn, en, subBn, subEn;
  final IconData icon;
  final Color color;
  final Widget page;
}

/// Everything a student needs in one place. The lists are posted by the
/// teachers from the staff panel (choose the "type" when posting).
class StudentCornerScreen extends StatelessWidget {
  const StudentCornerScreen({super.key});

  static Widget _list(NoticeKind k) => NoticesScreen(kind: k);

  static final _items = <_Item>[
    const _Item(
        'ফ্রি সিভি তৈরি',
        'Free CV Maker',
        'ফর্ম পূরণ করে PDF/ছবি ডাউনলোড',
        'Fill a form, download PDF or image',
        Icons.badge_rounded,
        Color(0xFF0B5E7A),
        CvFormScreen()),
    _Item(
        'ক্লাস রুটিন',
        'Class routine',
        'বিভাগ অনুযায়ী রুটিন',
        'Routine for each section',
        Icons.calendar_month_rounded,
        const Color(0xFFD9822B),
        _list(NoticeKind.classRoutine)),
    _Item(
        'পরীক্ষার রুটিন',
        'Exam routine',
        'আসন্ন পরীক্ষার সময়সূচি',
        'Upcoming exam schedule',
        Icons.event_note_rounded,
        const Color(0xFFC2410C),
        _list(NoticeKind.examRoutine)),
    const _Item(
        'পরীক্ষার ফলাফল',
        'Exam results',
        'শিক্ষা বোর্ড ও জাতীয় বিশ্ববিদ্যালয়',
        'Education board and National University',
        Icons.emoji_events_rounded,
        Color(0xFF0F9D8A),
        LinksScreen(groups: [resultLinks])),
    _Item(
        'সিলেবাস',
        'Syllabus',
        'বিষয়ভিত্তিক সিলেবাস',
        'Syllabus by subject',
        Icons.library_books_rounded,
        const Color(0xFF6D4AB0),
        _list(NoticeKind.syllabus)),
    _Item(
        'পুরনো প্রশ্নপত্র',
        'Previous questions',
        'আগের বছরের প্রশ্ন',
        'Questions from past years',
        Icons.quiz_rounded,
        const Color(0xFF0E7C66),
        _list(NoticeKind.questions)),
    _Item(
        'একাডেমিক ক্যালেন্ডার ও ছুটি',
        'Academic calendar & holidays',
        'সারা বছরের পরিকল্পনা ও ছুটির তালিকা',
        'Year plan and holiday list',
        Icons.date_range_rounded,
        AppColors.primary,
        _list(NoticeKind.calendar)),
    _Item(
        'বৃত্তি ও উপবৃত্তি',
        'Scholarships & stipends',
        'আবেদন ও তথ্য',
        'How to apply, and updates',
        Icons.volunteer_activism_rounded,
        const Color(0xFFD9475B),
        _list(NoticeKind.scholarship)),
    _Item(
        'ফর্ম ডাউনলোড',
        'Forms',
        'প্রত্যয়নপত্র, ছাড়পত্রের আবেদন ইত্যাদি',
        'Certificate, transfer and other forms',
        Icons.file_download_rounded,
        const Color(0xFF4F55D8),
        _list(NoticeKind.form)),
    const _Item(
        'দরকারি লিংক',
        'Useful links',
        'জাতীয় বিশ্ববিদ্যালয়, শিক্ষা বোর্ড, ভর্তি',
        'National University, education board, admission',
        Icons.public_rounded,
        Color(0xFF1D7FA8),
        LinksScreen()),
  ];

  @override
  Widget build(BuildContext context) {
    final bn = context.isBn;
    return Scaffold(
      appBar: AppBar(
          title: Text(context.tr('শিক্ষার্থী কর্নার', 'Student Corner'))),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: _items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          final it = _items[i];
          return Card(
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              leading: CircleAvatar(
                radius: 24,
                backgroundColor: it.color.withValues(alpha: 0.12),
                child: Icon(it.icon, color: it.color),
              ),
              title: Text(bn ? it.bn : it.en,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(bn ? it.subBn : it.subEn),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => it.page)),
            ),
          );
        },
      ),
    );
  }
}
