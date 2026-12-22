import 'package:flutter/material.dart';

import '../../core/academics.dart';
import '../../core/app_colors.dart';
import '../../core/language.dart';
import '../../data/admission_service.dart';
import '../../data/payment_service.dart';
import '../../widgets/form_kit.dart';
import '../payfee/pay_fee_screen.dart';
import 'admission_screen.dart';

/// "ভর্তি পেমেন্ট": find the admission by roll + mobile, then pay.
class AdmissionPaymentScreen extends StatefulWidget {
  const AdmissionPaymentScreen({super.key, this.roll, this.mobile});
  final String? roll;
  final String? mobile;

  @override
  State<AdmissionPaymentScreen> createState() => _AdmissionPaymentScreenState();
}

class _AdmissionPaymentScreenState extends State<AdmissionPaymentScreen> {
  final _form = GlobalKey<FormState>();
  late final _roll = TextEditingController(text: widget.roll);
  late final _mobile = TextEditingController(text: widget.mobile);
  bool _busy = false;
  bool _searched = false;
  Admission? _found;
  PaymentConfig? _cfg;

  @override
  void initState() {
    super.initState();
    if (widget.roll != null && widget.mobile != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _search());
    }
  }

  @override
  void dispose() {
    _roll.dispose();
    _mobile.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      final r = await Future.wait([
        AdmissionService.find(_roll.text, _mobile.text),
        PaymentService.config(),
      ]);
      if (!mounted) return;
      setState(() {
        _found = r[0] as Admission?;
        _cfg = r[1] as PaymentConfig;
        _searched = true;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(context.tr('খোঁজা যায়নি, ইন্টারনেট দেখুন।',
                'Could not search. Check the internet.'))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pay() async {
    final a = _found!, cfg = _cfg!;
    final amount = cfg.admissionFees[a.level.clamp(0, 3)];
    if (amount <= 0 || !cfg.hasNumber) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.tr(
              'ভর্তি ফি বা কলেজের পেমেন্ট নম্বর এখনো ঠিক করা হয়নি। হিসাব শাখায় যোগাযোগ করুন।',
              'The admission fee or payment number is not set yet. Contact the accounts office.'))));
      return;
    }
    final lv = kLevels[a.level.clamp(0, 3)];
    final p = await showModalBottomSheet<FeePayment>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => PaySheet(cfg: cfg, details: {
        'type': 'admission',
        'feeBn': 'ভর্তি ফি (${lv.bn})',
        'feeEn': 'Admission fee (${lv.en})',
        'amount': amount,
        'level': a.s('levelBn'),
        'session': a.s('session'),
        'department': a.s('department'),
        'className': a.s('className'),
        'roll': a.s('admissionRoll'),
        'name': a.s('nameBn'),
        'mobile': a.s('mobile'),
      }),
    );
    if (p == null || !mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle_rounded,
            color: Color(0xFF169B47), size: 54),
        title: Text(ctx.tr('তথ্য জমা হয়েছে', 'Submitted')),
        content: Text(ctx.tr(
            'রেফারেন্স: ${p.ref}\nহিসাব শাখা TrxID মিলিয়ে নিশ্চিত করলে "ইনভয়েস চেক" থেকে রসিদ ডাউনলোড করতে পারবেন।',
            'Reference: ${p.ref}\nAfter the accounts office confirms the TrxID, download the receipt from "Invoice check".')),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ctx.tr('ঠিক আছে', 'OK'))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BluePage(
      title: context.tr('ভর্তি পেমেন্ট', 'Admission Payment'),
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
          children: [
            PageHeader(
              icon: Icons.school_outlined,
              title: context.tr(
                  'ভর্তির জন্য ফি প্রদান করুন', 'Pay your admission fee'),
              subtitle: context.tr(
                  'পেমেন্টের জন্য আপনার শিক্ষাগত তথ্য প্রদান করুন',
                  'Give your academic details to pay'),
            ),
            const SizedBox(height: 18),
            FieldBox(children: [
              FieldLabel(context.tr('রোল', 'Roll')),
              KitText(
                controller: _roll,
                icon: Icons.manage_accounts_outlined,
                hint: context.tr('রোল', 'Roll'),
                maxLength: 20,
                validator: (v) =>
                    requiredField(v, context.tr('রোল দিন', 'Enter roll')),
              ),
              FieldLabel(context.tr('মোবাইল', 'Mobile')),
              KitText(
                controller: _mobile,
                icon: Icons.phone_outlined,
                hint: context.tr('মোবাইল', 'Mobile'),
                digits: true,
                maxLength: 11,
                keyboard: TextInputType.phone,
                validator: (v) => mobileRe.hasMatch((v ?? '').trim())
                    ? null
                    : context.tr(
                        'সঠিক মোবাইল নম্বর দিন', 'Enter a valid mobile'),
              ),
            ]),
            const SizedBox(height: 24),
            GradientButton(
              label: context.tr('ফি খুঁজুন', 'Find fee'),
              icon: Icons.search_rounded,
              busy: _busy,
              onPressed: _search,
            ),
            if (_searched) ...[
              const SizedBox(height: 22),
              _found == null ? _notFound() : _result(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _notFound() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4E5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
              context.tr('এই রোল ও মোবাইলে কোনো ভর্তি আবেদন পাওয়া যায়নি।',
                  'No admission found for this roll and mobile.'),
              style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(context.tr('আগে অনলাইন ভর্তি ফর্ম পূরণ করুন।',
              'Please fill in the online admission form first.')),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const AdmissionScreen())),
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: Text(context.tr('অনলাইন ভর্তি', 'Online admission')),
          ),
        ]),
      );

  Widget _result() {
    final a = _found!;
    final amount = _cfg!.admissionFees[a.level.clamp(0, 3)];
    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            SizedBox(
                width: 100,
                child: Text(k,
                    style: const TextStyle(color: AppColors.textSecondary))),
            Expanded(
                child: Text(v,
                    style: const TextStyle(fontWeight: FontWeight.w600))),
          ]),
        );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE6EAF0)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        row(context.tr('নাম', 'Name'), a.s('nameBn')),
        row(context.tr('লেভেল', 'Level'), a.s('levelBn')),
        row(context.tr('বিভাগ', 'Department'), a.s('department')),
        row(context.tr('শ্রেণি', 'Class'), a.s('className')),
        row(context.tr('শিক্ষাবর্ষ', 'Session'), toBnDigits(a.s('session'))),
        const Divider(height: 22),
        Row(children: [
          Text(context.tr('ভর্তি ফি', 'Admission fee'),
              style: const TextStyle(fontSize: 15)),
          const Spacer(),
          Text(
              amount > 0
                  ? '৳ ${formatNumber(amount, context.lang)}'
                  : context.tr('এখনো ঠিক হয়নি', 'Not set yet'),
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark)),
        ]),
        const SizedBox(height: 14),
        GradientButton(
          label: context.tr('পেমেন্ট করুন', 'Pay now'),
          icon: Icons.payments_outlined,
          onPressed: _pay,
        ),
      ]),
    );
  }
}
