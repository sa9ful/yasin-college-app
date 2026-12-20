import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/app_colors.dart';
import '../../core/language.dart';
import 'cv_data.dart';
import 'cv_preview_screen.dart';

/// Free CV maker: fill the form, then preview and download as PDF or PNG.
/// Nothing is sent to the internet; the draft stays on the phone.
class CvFormScreen extends StatefulWidget {
  const CvFormScreen({super.key});

  @override
  State<CvFormScreen> createState() => _CvFormScreenState();
}

class _CvFormScreenState extends State<CvFormScreen> {
  final _form = GlobalKey<FormState>();
  CvData? _d;

  @override
  void initState() {
    super.initState();
    CvData.load().then((d) => setState(() => _d = d));
  }

  @override
  void dispose() {
    _d?.save();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final res = await FilePicker.pickFiles(
        type: FileType.image, compressionQuality: 80);
    final path = res?.files.single.path;
    if (path == null) return;
    final dir = await getApplicationSupportDirectory();
    final ext = path.split('.').last;
    // New name each time so the preview doesn't show an old cached photo.
    final out = File(
        '${dir.path}/cv_photo_${DateTime.now().millisecondsSinceEpoch}.$ext');
    await File(path).copy(out.path);
    final old = _d!.photoPath;
    if (old.isNotEmpty && old != out.path) {
      File(old).delete().catchError((_) => File(old));
    }
    setState(() => _d!.photoPath = out.path);
  }

  void _preview() {
    if (!_form.currentState!.validate()) return;
    _d!.save();
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => CvPreviewScreen(data: _d!)));
  }

  Widget _field(String label, String value, ValueChanged<String> onChanged,
      {String? hint,
      int lines = 1,
      bool required = false,
      TextInputType? keyboard}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        initialValue: value,
        onChanged: onChanged,
        minLines: lines,
        maxLines: lines == 1 ? 1 : lines + 4,
        keyboardType: lines > 1 ? TextInputType.multiline : keyboard,
        decoration: InputDecoration(
          labelText: required ? '$label *' : label,
          hintText: hint,
          alignLabelWithHint: lines > 1,
        ),
        validator: required
            ? (v) => (v ?? '').trim().isEmpty
                ? context.tr('এটি পূরণ করুন', 'Please fill this in')
                : null
            : null,
      ),
    );
  }

  Widget _section(String title, IconData icon, List<Widget> children,
      {String? note}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 16.5, fontWeight: FontWeight.w700)),
              ),
            ]),
            if (note != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(note,
                    style: const TextStyle(
                        fontSize: 12.5, color: AppColors.textSecondary)),
              ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _removeButton(VoidCallback onTap) => Align(
        alignment: Alignment.centerRight,
        child: TextButton.icon(
          onPressed: onTap,
          icon: const Icon(Icons.delete_outline_rounded, size: 18),
          label: Text(context.tr('মুছুন', 'Remove')),
          style: TextButton.styleFrom(foregroundColor: const Color(0xFFD14343)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final tr = context.tr;
    return Scaffold(
      appBar: AppBar(title: Text(tr('ফ্রি সিভি তৈরি', 'Free CV Maker'))),
      bottomNavigationBar: d == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed: _preview,
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52)),
                  icon: const Icon(Icons.visibility_rounded),
                  label: Text(
                      tr('সিভি দেখুন ও ডাউনলোড করুন',
                          'Preview and download CV'),
                      style: const TextStyle(fontSize: 16.5)),
                ),
              ),
            ),
      body: d == null
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: AppColors.sky,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      tr('ইংরেজিতে লিখলে সিভি সবচেয়ে সুন্দর দেখায়। যা লিখবেন তা শুধু আপনার ফোনেই থাকবে, পরে এসে আবার বদলাতে পারবেন।',
                          'A CV looks best in English. What you type stays only on your phone, and you can come back to change it.'),
                      style: const TextStyle(fontSize: 13.5, height: 1.4),
                    ),
                  ),
                  _section(
                      tr('ছবি ও নাম', 'Photo and name'), Icons.person_rounded, [
                    Row(children: [
                      GestureDetector(
                        onTap: _pickPhoto,
                        child: Container(
                          width: 84,
                          height: 104,
                          decoration: BoxDecoration(
                            color: AppColors.sky,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: const Color(0xFFF5B83D), width: 2.5),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: d.photoPath.isNotEmpty &&
                                  File(d.photoPath).existsSync()
                              ? Image.file(File(d.photoPath), fit: BoxFit.cover)
                              : const Icon(Icons.add_a_photo_rounded,
                                  color: AppColors.primary, size: 32),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _pickPhoto,
                              icon: const Icon(Icons.photo_library_rounded),
                              label: Text(tr('ছবি বাছাই করুন', 'Choose photo')),
                            ),
                            const SizedBox(height: 4),
                            Text(
                                tr('পাসপোর্ট সাইজের পরিষ্কার ছবি দিন',
                                    'Use a clear passport-style photo'),
                                style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                    ]),
                    const SizedBox(height: 14),
                    _field(
                        tr('পুরো নাম', 'Full name'), d.name, (v) => d.name = v,
                        hint: 'e.g. Md. Rahim Uddin', required: true),
                    _field(tr('পদবি / পরিচিতি', 'Title / headline'), d.headline,
                        (v) => d.headline = v,
                        hint:
                            'e.g. BA (Hons) in Accounting | Computer Operator'),
                  ]),
                  _section(tr('যোগাযোগ', 'Contact'), Icons.call_rounded, [
                    _field(
                        tr('মোবাইল', 'Mobile'), d.mobile, (v) => d.mobile = v,
                        keyboard: TextInputType.phone),
                    _field(tr('ই-মেইল', 'E-mail'), d.email, (v) => d.email = v,
                        keyboard: TextInputType.emailAddress),
                    _field(tr('ঠিকানা', 'Address'), d.address,
                        (v) => d.address = v,
                        lines: 2, hint: 'e.g. Faridpur Sadar, Faridpur'),
                  ]),
                  _section(tr('নিজের সম্পর্কে', 'Professional summary'),
                      Icons.notes_rounded, [
                    _field(tr('সংক্ষেপে নিজের পরিচয়', 'A short introduction'),
                        d.summary, (v) => d.summary = v,
                        lines: 4,
                        hint:
                            'e.g. Hard-working graduate with good computer and communication skills…'),
                  ]),
                  _section(
                      tr('অভিজ্ঞতা', 'Experience'),
                      Icons.work_rounded,
                      [
                        for (var i = 0; i < d.experiences.length; i++)
                          _experienceBox(d, i),
                        OutlinedButton.icon(
                          onPressed: () =>
                              setState(() => d.experiences.add(CvExperience())),
                          icon: const Icon(Icons.add_rounded),
                          label: Text(tr('আরেকটি অভিজ্ঞতা যোগ করুন',
                              'Add another experience')),
                        ),
                        const SizedBox(height: 12),
                      ],
                      note: tr('অভিজ্ঞতা না থাকলে খালি রাখুন',
                          'Leave empty if you have none')),
                  _section(
                      tr('শিক্ষাগত যোগ্যতা', 'Education'),
                      Icons.school_rounded,
                      [
                        for (var i = 0; i < d.educations.length; i++)
                          _educationBox(d, i),
                        OutlinedButton.icon(
                          onPressed: () =>
                              setState(() => d.educations.add(CvEducation())),
                          icon: const Icon(Icons.add_rounded),
                          label: Text(tr('আরেকটি যোগ করুন', 'Add another')),
                        ),
                        const SizedBox(height: 12),
                      ],
                      note: tr('সবচেয়ে নতুনটি আগে লিখুন',
                          'Put the most recent first')),
                  _section(
                      tr('দক্ষতা, ভাষা ও আগ্রহ',
                          'Skills, languages and interests'),
                      Icons.star_rounded,
                      [
                        _field(tr('দক্ষতা', 'Core skills'), d.skills,
                            (v) => d.skills = v,
                            lines: 4,
                            hint:
                                'Computer (MS Office)\nCommunication\nTeamwork'),
                        _field(tr('ভাষা', 'Languages'), d.languages,
                            (v) => d.languages = v,
                            lines: 2,
                            hint: 'Bengali – Native\nEnglish – Fluent'),
                        _field(tr('আগ্রহ', 'Interests'), d.interests,
                            (v) => d.interests = v,
                            lines: 2, hint: 'Reading\nTravelling'),
                      ],
                      note: tr('প্রতিটি আলাদা লাইনে লিখুন',
                          'Write each one on its own line')),
                  _section(
                      tr('রেফারেন্স', 'Reference'),
                      Icons.handshake_rounded,
                      [
                        _field(tr('রেফারেন্স', 'Reference'), d.reference,
                            (v) => d.reference = v,
                            lines: 2, hint: 'Able to provide if asked.'),
                      ],
                      note: tr(
                          'খালি রাখলে লেখা থাকবে "Able to provide if asked."',
                          'If empty, the CV says "Able to provide if asked."')),
                ],
              ),
            ),
    );
  }

  Widget _experienceBox(CvData d, int i) {
    final e = d.experiences[i];
    final tr = context.tr;
    return Container(
      key: ObjectKey(e),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(children: [
        _field(tr('পদ', 'Job title'), e.title, (v) => e.title = v,
            hint: 'e.g. Computer Operator'),
        _field(tr('প্রতিষ্ঠান', 'Organisation'), e.org, (v) => e.org = v,
            hint: 'e.g. ABC Enterprise, Faridpur'),
        _field(tr('সময়কাল', 'Period'), e.period, (v) => e.period = v,
            hint: 'e.g. 2023 – Present'),
        _field(
            tr('কী কী কাজ করেছেন (প্রতিটি আলাদা লাইনে)',
                'What you did (one per line)'),
            e.points,
            (v) => e.points = v,
            lines: 3),
        if (d.experiences.length > 1)
          _removeButton(() => setState(() => d.experiences.removeAt(i))),
      ]),
    );
  }

  Widget _educationBox(CvData d, int i) {
    final e = d.educations[i];
    final tr = context.tr;
    return Container(
      key: ObjectKey(e),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(children: [
        _field(tr('ডিগ্রি / পরীক্ষা', 'Degree / exam'), e.degree,
            (v) => e.degree = v,
            hint: 'e.g. Higher Secondary Certificate (HSC)'),
        _field(tr('প্রতিষ্ঠান', 'Institution'), e.institute,
            (v) => e.institute = v,
            hint: 'e.g. Govt. Yasin College, Faridpur'),
        Row(children: [
          Expanded(
            child: _field(tr('ফলাফল', 'Result'), e.result, (v) => e.result = v,
                hint: 'GPA 5.00 / 5.00'),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _field(tr('পাসের সাল', 'Passing year'), e.passYear,
                (v) => e.passYear = v,
                hint: '2021', keyboard: TextInputType.number),
          ),
        ]),
        _field(tr('সেশন (ঐচ্ছিক)', 'Session (optional)'), e.years,
            (v) => e.years = v,
            hint: 'e.g. 2020 – 2021'),
        if (d.educations.length > 1)
          _removeButton(() => setState(() => d.educations.removeAt(i))),
      ]),
    );
  }
}
