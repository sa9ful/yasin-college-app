import 'package:flutter/material.dart';

import '../../core/language.dart';
import '../../data/admission_service.dart';
import '../../widgets/doc_preview.dart';

/// The filled admission form as a printable A4 page.
class AdmissionFormDoc extends StatelessWidget {
  const AdmissionFormDoc({super.key, required this.admission});
  final Admission admission;

  @override
  Widget build(BuildContext context) {
    final a = admission;
    final exam = a.s('prevExam');
    const status = {
      'pending': 'যাচাই চলছে',
      'accepted': 'গৃহীত',
      'rejected': 'বাতিল'
    };
    return DocPreviewScreen(
      title: context.tr('আবেদন ফর্ম', 'Application form'),
      fileName: 'Admission_Form_${a.s('admissionRoll')}',
      page: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const DocLetterhead(title: 'অনলাইন ভর্তি আবেদন ফর্ম'),
          Row(children: [
            Text('আবেদন নম্বর: ${a.appNo}',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const Spacer(),
            Text('অবস্থা: ${status[a.status]}'),
          ]),
          if (a.createdAt != null)
            Text('জমার তারিখ: ${formatDate(a.createdAt!, AppLang.bn)}'),
          const SizedBox(height: 10),
          DocTable(heading: 'শিক্ষাগত তথ্য', rows: [
            ('লেভেল', a.s('levelBn')),
            ('শিক্ষাবর্ষ', toBnDigits(a.s('session'))),
            ('বিভাগ', a.s('department')),
            ('শ্রেণি', a.s('className')),
            ('$exam জিপিএ', toBnDigits(a.s('gpa'))),
            ('$exam রোল', toBnDigits(a.s('prevRoll'))),
            ('পাসের বছর', toBnDigits(a.s('passYear'))),
          ]),
          DocTable(heading: 'ব্যক্তিগত তথ্য', rows: [
            ('নাম (বাংলা)', a.s('nameBn')),
            ('নাম (ইংরেজি)', a.s('nameEn')),
            ('পিতার নাম', a.s('father')),
            ('মাতার নাম', a.s('mother')),
            ('জন্মতারিখ', toBnDigits(a.s('dob'))),
            ('লিঙ্গ', a.s('gender')),
            ('ধর্ম', a.s('religion')),
            ('মোবাইল', toBnDigits(a.s('mobile'))),
            ('বর্তমান ঠিকানা', a.s('presentAddress')),
            ('স্থায়ী ঠিকানা', a.s('permanentAddress')),
          ]),
          DocTable(heading: 'অন্যান্য তথ্য', rows: [
            ('ভর্তি রোল', a.s('admissionRoll')),
            ('অভিভাবকের নাম', a.s('guardian')),
            ('অভিভাবকের মোবাইল', toBnDigits(a.s('guardianMobile'))),
            ('কোটা', a.s('quota')),
          ]),
          const SizedBox(height: 6),
          const Text(
              'আমি ঘোষণা করছি যে, উপরের সব তথ্য সঠিক। ভুল তথ্য দিলে ভর্তি বাতিল হতে পারে।'),
          const SizedBox(height: 46),
          Row(children: const [
            Expanded(child: _Sign('আবেদনকারীর স্বাক্ষর')),
            SizedBox(width: 40),
            Expanded(child: _Sign('অভিভাবকের স্বাক্ষর')),
            SizedBox(width: 40),
            Expanded(child: _Sign('অধ্যক্ষের স্বাক্ষর')),
          ]),
        ],
      ),
    );
  }
}

class _Sign extends StatelessWidget {
  const _Sign(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Column(children: [
        Container(height: 0.8, color: const Color(0xFF5B6472)),
        const SizedBox(height: 4),
        Text(text, style: const TextStyle(fontSize: 9.5)),
      ]);
}
