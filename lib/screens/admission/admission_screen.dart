import 'package:flutter/material.dart';

import '../../core/academics.dart';
import '../../core/app_colors.dart';
import '../../core/language.dart';
import '../../core/links.dart';
import '../../data/admission_service.dart';
import '../../widgets/form_kit.dart';
import '../links_screen.dart';
import 'admission_form_doc.dart';
import 'admission_payment_screen.dart';

/// Online admission in three steps: academic, personal, other.
class AdmissionScreen extends StatefulWidget {
  const AdmissionScreen({super.key});

  @override
  State<AdmissionScreen> createState() => _AdmissionScreenState();
}

class _AdmissionScreenState extends State<AdmissionScreen> {
  int _step = 0;
  bool _busy = false;
  final _forms = [
    GlobalKey<FormState>(),
    GlobalKey<FormState>(),
    GlobalKey<FormState>()
  ];

  // Step 1
  int? _level;
  String? _session;
  int? _dept;
  int? _cls;
  final _gpa = TextEditingController();
  final _prevRoll = TextEditingController();
  String? _passYear;
  // Step 2
  final _nameBn = TextEditingController();
  final _nameEn = TextEditingController();
  final _father = TextEditingController();
  final _mother = TextEditingController();
  DateTime? _dob;
  String? _gender;
  String? _religion;
  final _mobile = TextEditingController();
  final _presentAddr = TextEditingController();
  final _permAddr = TextEditingController();
  // Step 3
  final _admRoll = TextEditingController();
  final _guardian = TextEditingController();
  final _guardianMobile = TextEditingController();
  String _quota = 'নেই';
  bool _agree = false;

  @override
  void dispose() {
    for (final c in [
      _gpa,
      _prevRoll,
      _nameBn,
      _nameEn,
      _father,
      _mother,
      _mobile,
      _presentAddr,
      _permAddr,
      _admRoll,
      _guardian,
      _guardianMobile,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String get _req => context.tr('এটি পূরণ করুন', 'Required');
  String? _need(String? v) => requiredField(v, _req);
  String? _needSel(Object? v) => v == null ? _req : null;
  String _t(Opt o) => context.tr(o.bn, o.en);

  void _next() {
    if (!_forms[_step].currentState!.validate()) return;
    if (_step == 1 && _dob == null) {
      _snack(context.tr('জন্মতারিখ দিন', 'Select date of birth'));
      return;
    }
    if (_step < 2) {
      setState(() => _step++);
    } else {
      _submit();
    }
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _submit() async {
    if (!_agree) {
      _snack(context.tr('ঘোষণায় টিক দিন', 'Please tick the declaration'));
      return;
    }
    final exam = previousExam(_level!);
    final data = <String, dynamic>{
      'level': _level,
      'levelBn': kLevels[_level!].bn,
      'session': _session,
      'department': kDepartments[_level]![_dept!].bn,
      'className': kClasses[_level]![_cls!].bn,
      'prevExam': exam.bn,
      'gpa': _gpa.text.trim(),
      'prevRoll': _prevRoll.text.trim(),
      'passYear': _passYear,
      'nameBn': _nameBn.text.trim(),
      'nameEn': _nameEn.text.trim(),
      'father': _father.text.trim(),
      'mother': _mother.text.trim(),
      'dob':
          '${_dob!.day.toString().padLeft(2, '0')}-${_dob!.month.toString().padLeft(2, '0')}-${_dob!.year}',
      'gender': _gender,
      'religion': _religion,
      'mobile': _mobile.text.trim(),
      'presentAddress': _presentAddr.text.trim(),
      'permanentAddress': _permAddr.text.trim(),
      'admissionRoll': _admRoll.text.trim().toUpperCase(),
      'guardian': _guardian.text.trim(),
      'guardianMobile': _guardianMobile.text.trim(),
      'quota': _quota,
    };
    setState(() => _busy = true);
    try {
      final a = await AdmissionService.submit(data);
      if (!mounted) return;
      setState(() => _busy = false);
      await _done(a);
    } on StateError {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack(context.tr(
          'এই রোল ও মোবাইলের আবেদন আগেই যাচাই হয়ে গেছে, আর বদলানো যাবে না।',
          'This application was already reviewed and cannot be changed.'));
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack(context.tr('জমা দেওয়া যায়নি, ইন্টারনেট দেখে আবার চেষ্টা করুন।',
          'Could not submit. Check the internet and try again.'));
    }
  }

  Future<void> _done(Admission a) async {
    final nav = Navigator.of(context);
    final go = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle_rounded,
            color: Color(0xFF169B47), size: 56),
        title: Text(ctx.tr('আবেদন জমা হয়েছে', 'Application submitted')),
        content: Text(ctx.tr(
            'আবেদন নম্বর: ${a.appNo}\nভর্তি রোল ও মোবাইল নম্বর মনে রাখুন। এগুলো দিয়ে ফর্ম ডাউনলোড, ভর্তি পেমেন্ট আর ইনভয়েস চেক করতে পারবেন।',
            'Application no: ${a.appNo}\nKeep your admission roll and mobile number. You need them to download the form, pay and check the invoice.')),
        actionsOverflowDirection: VerticalDirection.down,
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, 'form'),
              child: Text(ctx.tr('ফর্ম ডাউনলোড', 'Download form'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, 'pay'),
              child: Text(ctx.tr('ভর্তি পেমেন্ট', 'Pay admission fee'))),
        ],
      ),
    );
    nav.pop();
    if (go == 'form') {
      nav.push(
          MaterialPageRoute(builder: (_) => AdmissionFormDoc(admission: a)));
    } else if (go == 'pay') {
      nav.push(MaterialPageRoute(
          builder: (_) => AdmissionPaymentScreen(
              roll: a.s('admissionRoll'), mobile: a.s('mobile'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = [
      context.tr('শিক্ষাগত তথ্য', 'Academic'),
      context.tr('ব্যক্তিগত তথ্য', 'Personal'),
      context.tr('অন্যান্য তথ্য', 'Other'),
    ];
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step--);
      },
      child: BluePage(
        title: labels[_step],
        actions: [
          IconButton(
            tooltip: context.tr('জাতীয় বিশ্ববিদ্যালয় / বোর্ড ওয়েবসাইট',
                'NU / board websites'),
            icon: const Icon(Icons.public_rounded),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const LinksScreen(groups: [admissionLinks]))),
          ),
        ],
        bottom: Container(
          color: const Color(0xFFF7F9FC),
          padding: EdgeInsets.fromLTRB(
              16, 12, 16, 12 + MediaQuery.of(context).padding.bottom),
          child: GradientButton(
            label: _step < 2
                ? context.tr('চালিয়ে যান', 'Continue')
                : context.tr('আবেদন জমা দিন', 'Submit application'),
            busy: _busy,
            onPressed: _next,
          ),
        ),
        child: Column(children: [
          _Steps(step: _step, labels: labels),
          const Divider(height: 1, color: Color(0xFFEDF0F5)),
          Expanded(
            child: IndexedStack(index: _step, children: [
              _page(0, _academic()),
              _page(1, _personal()),
              _page(2, _other()),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _page(int i, List<Widget> children) => Form(
        key: _forms[i],
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: children,
        ),
      );

  List<Widget> _academic() {
    final set = _level != null;
    final exam = set
        ? _t(previousExam(_level!))
        : context.tr('পূর্ববর্তী পরীক্ষা', 'Previous exam');
    return [
      FieldLabel(context.tr('লেভেল', 'Level')),
      KitDropdown<int>(
        icon: Icons.school_outlined,
        hint: context.tr('লেভেল নির্বাচন করুন', 'Select level'),
        value: _level,
        validator: _needSel,
        items: [for (var i = 0; i < kLevels.length; i++) (i, _t(kLevels[i]))],
        onChanged: (v) => setState(() {
          _level = v;
          _dept = null;
          _cls = null;
        }),
      ),
      FieldLabel(context.tr('শিক্ষাবর্ষ', 'Session')),
      KitDropdown<String>(
        icon: Icons.calendar_today_outlined,
        hint: context.tr('শিক্ষাবর্ষ নির্বাচন করুন', 'Select session'),
        value: _session,
        validator: _needSel,
        items: [
          for (final s in sessionList()) (s, context.isBn ? toBnDigits(s) : s)
        ],
        onChanged: (v) => setState(() => _session = v),
      ),
      FieldLabel(context.tr('বিভাগ', 'Department')),
      KitDropdown<int>(
        icon: Icons.account_tree_outlined,
        hint: context.tr('বিভাগ নির্বাচন করুন', 'Select department'),
        value: _dept,
        enabled: set,
        validator: _needSel,
        items: set
            ? [
                for (var i = 0; i < kDepartments[_level]!.length; i++)
                  (i, _t(kDepartments[_level]![i]))
              ]
            : const [],
        onChanged: (v) => setState(() => _dept = v),
      ),
      FieldLabel(context.tr('শ্রেণি', 'Class / Year')),
      KitDropdown<int>(
        icon: Icons.class_outlined,
        hint: context.tr('শ্রেণি নির্বাচন করুন', 'Select class'),
        value: _cls,
        enabled: set,
        validator: _needSel,
        items: set
            ? [
                for (var i = 0; i < kClasses[_level]!.length; i++)
                  (i, _t(kClasses[_level]![i]))
              ]
            : const [],
        onChanged: (v) => setState(() => _cls = v),
      ),
      FieldLabel(context.tr('$exam জিপিএ', '$exam GPA')),
      KitText(
        controller: _gpa,
        icon: Icons.emoji_events_outlined,
        hint: context.tr('$exam জিপিএ লিখুন', 'Enter $exam GPA'),
        keyboard: const TextInputType.numberWithOptions(decimal: true),
        maxLength: 4,
        validator: (v) {
          final n = double.tryParse((v ?? '').trim());
          if (n == null || n < 1 || n > 5) {
            return context.tr(
                'সঠিক জিপিএ দিন (১-৫)', 'Enter a GPA from 1 to 5');
          }
          return null;
        },
      ),
      FieldLabel(context.tr('$exam রোল নম্বর', '$exam roll number')),
      KitText(
        controller: _prevRoll,
        icon: Icons.manage_accounts_outlined,
        hint: context.tr('$exam রোল নম্বর লিখুন', 'Enter $exam roll'),
        digits: true,
        maxLength: 12,
        validator: _need,
      ),
      FieldLabel(context.tr('পাসের বছর', 'Passing year')),
      KitDropdown<String>(
        icon: Icons.calendar_month_outlined,
        hint: context.tr('পাসের বছর নির্বাচন করুন', 'Select passing year'),
        value: _passYear,
        validator: _needSel,
        items: [
          for (final y in passYears()) (y, context.isBn ? toBnDigits(y) : y)
        ],
        onChanged: (v) => setState(() => _passYear = v),
      ),
    ];
  }

  List<Widget> _personal() => [
        FieldLabel(context.tr('পূর্ণ নাম (বাংলায়)', 'Full name (Bangla)')),
        KitText(
            controller: _nameBn,
            icon: Icons.person_outline_rounded,
            hint: context.tr('বাংলায় পূর্ণ নাম লিখুন', 'Name in Bangla'),
            validator: _need),
        FieldLabel(context.tr('পূর্ণ নাম (ইংরেজিতে)', 'Full name (English)')),
        KitText(
            controller: _nameEn,
            icon: Icons.badge_outlined,
            hint: context.tr('ইংরেজিতে পূর্ণ নাম লিখুন', 'Name in English'),
            validator: _need),
        FieldLabel(context.tr('পিতার নাম', "Father's name")),
        KitText(
            controller: _father,
            icon: Icons.man_outlined,
            hint: context.tr('পিতার নাম লিখুন', "Enter father's name"),
            validator: _need),
        FieldLabel(context.tr('মাতার নাম', "Mother's name")),
        KitText(
            controller: _mother,
            icon: Icons.woman_outlined,
            hint: context.tr('মাতার নাম লিখুন', "Enter mother's name"),
            validator: _need),
        FieldLabel(context.tr('জন্মতারিখ', 'Date of birth')),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () async {
            final now = DateTime.now();
            final d = await showDatePicker(
              context: context,
              initialDate: _dob ?? DateTime(now.year - 17),
              firstDate: DateTime(now.year - 60),
              lastDate: DateTime(now.year - 12),
            );
            if (d != null) setState(() => _dob = d);
          },
          child: InputDecorator(
            decoration: kitDecoration(Icons.cake_outlined,
                context.tr('জন্মতারিখ নির্বাচন করুন', 'Select date')),
            isEmpty: _dob == null,
            child: _dob == null
                ? null
                : Text(formatDate(_dob!, context.lang),
                    style: const TextStyle(fontSize: 15)),
          ),
        ),
        FieldLabel(context.tr('লিঙ্গ', 'Gender')),
        KitDropdown<String>(
          icon: Icons.wc_rounded,
          hint: context.tr('লিঙ্গ নির্বাচন করুন', 'Select gender'),
          value: _gender,
          validator: _needSel,
          items: [
            ('পুরুষ', context.tr('পুরুষ', 'Male')),
            ('নারী', context.tr('নারী', 'Female')),
            ('অন্যান্য', context.tr('অন্যান্য', 'Other')),
          ],
          onChanged: (v) => setState(() => _gender = v),
        ),
        FieldLabel(context.tr('ধর্ম', 'Religion')),
        KitDropdown<String>(
          icon: Icons.auto_awesome_outlined,
          hint: context.tr('ধর্ম নির্বাচন করুন', 'Select religion'),
          value: _religion,
          validator: _needSel,
          items: [
            ('ইসলাম', context.tr('ইসলাম', 'Islam')),
            ('হিন্দু', context.tr('হিন্দু', 'Hindu')),
            ('বৌদ্ধ', context.tr('বৌদ্ধ', 'Buddhist')),
            ('খ্রিস্টান', context.tr('খ্রিস্টান', 'Christian')),
            ('অন্যান্য', context.tr('অন্যান্য', 'Other')),
          ],
          onChanged: (v) => setState(() => _religion = v),
        ),
        FieldLabel(context.tr('মোবাইল নম্বর', 'Mobile number')),
        KitText(
          controller: _mobile,
          icon: Icons.phone_android_rounded,
          hint: context.tr('আপনার মোবাইল নম্বর লিখুন', 'Your mobile number'),
          digits: true,
          maxLength: 11,
          keyboard: TextInputType.phone,
          validator: (v) => mobileRe.hasMatch((v ?? '').trim())
              ? null
              : context.tr('সঠিক ১১ সংখ্যার মোবাইল নম্বর দিন',
                  'Enter a valid 11-digit mobile'),
        ),
        FieldLabel(context.tr('বর্তমান ঠিকানা', 'Present address')),
        KitText(
            controller: _presentAddr,
            icon: Icons.home_outlined,
            hint: context.tr('গ্রাম/মহল্লা, ডাকঘর, উপজেলা, জেলা',
                'Village, post, upazila, district'),
            maxLength: 200,
            maxLines: 3,
            validator: _need),
        FieldLabel(context.tr('স্থায়ী ঠিকানা', 'Permanent address')),
        KitText(
            controller: _permAddr,
            icon: Icons.location_city_outlined,
            hint: context.tr('গ্রাম/মহল্লা, ডাকঘর, উপজেলা, জেলা',
                'Village, post, upazila, district'),
            maxLength: 200,
            maxLines: 3,
            validator: _need),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => _permAddr.text = _presentAddr.text),
            icon: const Icon(Icons.copy_all_rounded, size: 18),
            label: Text(context.tr('বর্তমান ঠিকানার মতোই', 'Same as present')),
          ),
        ),
      ];

  List<Widget> _other() => [
        FieldLabel(context.tr('ভর্তি রোল', 'Admission roll')),
        KitText(
          controller: _admRoll,
          icon: Icons.assignment_ind_outlined,
          hint:
              context.tr('ভর্তি রোল / আবেদন রোল লিখুন', 'Enter admission roll'),
          maxLength: 20,
          validator: (v) =>
              RegExp(r'^[A-Za-z0-9-]{3,20}$').hasMatch((v ?? '').trim())
                  ? null
                  : context.tr(
                      'সঠিক রোল দিন (শুধু সংখ্যা/অক্ষর)', 'Enter a valid roll'),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
              context.tr(
                  'মেধাতালিকা বা আবেদনের রোল দিন। এই রোল আর মোবাইল নম্বর দিয়ে পরে ফর্ম, পেমেন্ট আর ইনভয়েস পাবেন।',
                  'Use your merit list / application roll. You will need it with your mobile later.'),
              style: const TextStyle(
                  fontSize: 12.5, color: AppColors.textSecondary)),
        ),
        FieldLabel(context.tr('অভিভাবকের নাম', "Guardian's name")),
        KitText(
            controller: _guardian,
            icon: Icons.family_restroom_rounded,
            hint: context.tr('অভিভাবকের নাম লিখুন', "Enter guardian's name"),
            validator: _need),
        FieldLabel(context.tr('অভিভাবকের মোবাইল', "Guardian's mobile")),
        KitText(
          controller: _guardianMobile,
          icon: Icons.phone_rounded,
          hint: context.tr('অভিভাবকের মোবাইল নম্বর লিখুন', "Guardian's mobile"),
          digits: true,
          maxLength: 11,
          keyboard: TextInputType.phone,
          validator: (v) => mobileRe.hasMatch((v ?? '').trim())
              ? null
              : context.tr('সঠিক ১১ সংখ্যার মোবাইল নম্বর দিন',
                  'Enter a valid 11-digit mobile'),
        ),
        FieldLabel(context.tr('কোটা (যদি থাকে)', 'Quota (if any)')),
        KitDropdown<String>(
          icon: Icons.verified_outlined,
          hint: '',
          value: _quota,
          items: [
            ('নেই', context.tr('নেই', 'None')),
            ('মুক্তিযোদ্ধা', context.tr('মুক্তিযোদ্ধা', 'Freedom fighter')),
            ('প্রতিবন্ধী', context.tr('প্রতিবন্ধী', 'Disability')),
            (
              'ক্ষুদ্র নৃগোষ্ঠী',
              context.tr('ক্ষুদ্র নৃগোষ্ঠী', 'Ethnic minority')
            ),
            ('পোষ্য', context.tr('পোষ্য', 'Ward of staff')),
          ],
          onChanged: (v) => setState(() => _quota = v ?? 'নেই'),
        ),
        const SizedBox(height: 16),
        CheckboxListTile(
          value: _agree,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          onChanged: (v) => setState(() => _agree = v ?? false),
          title: Text(context.tr(
              'আমি ঘোষণা করছি যে, উপরের সব তথ্য সঠিক। ভুল তথ্য দিলে ভর্তি বাতিল হতে পারে।',
              'I declare that all information above is correct. Wrong information may cancel the admission.')),
        ),
      ];
}

class _Steps extends StatelessWidget {
  const _Steps({required this.step, required this.labels});
  final int step;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    Widget bar(bool on) => Expanded(
          child: Container(
            height: 5,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: on
                  ? AppColors.primary.withValues(alpha: 0.75)
                  : const Color(0xFFE6EAF0),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 18, 10, 14),
      child: Row(children: [
        for (var i = 0; i < 3; i++)
          Expanded(
            child: Column(children: [
              Row(children: [
                bar(i <= step),
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == step
                        ? const Color(0xFFD7E9FB)
                        : i < step
                            ? AppColors.primary
                            : const Color(0xFFE6EAF0),
                  ),
                  child: i < step
                      ? const Icon(Icons.check_rounded,
                          color: Colors.white, size: 19)
                      : Text(formatNumber(i + 1, context.lang),
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: i == step
                                  ? AppColors.primary
                                  : const Color(0xFF5B6472))),
                ),
                bar(i < step),
              ]),
              const SizedBox(height: 8),
              Text(labels[i],
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: i == step ? FontWeight.w800 : FontWeight.w500,
                      color: i == step
                          ? AppColors.primary
                          : const Color(0xFF8792A2))),
            ]),
          ),
      ]),
    );
  }
}
