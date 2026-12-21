import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_colors.dart';
import '../../core/language.dart';
import '../../core/academics.dart';
import '../../data/payment_service.dart';

/// "আবেদন ফি প্রদান": pick a fee, fill details, pay by bKash/Nagad/Rocket
/// and give the TrxID. The accountant checks it in the staff panel.
class PayFeeScreen extends StatefulWidget {
  const PayFeeScreen({super.key});

  @override
  State<PayFeeScreen> createState() => _PayFeeScreenState();
}

class _PayFeeScreenState extends State<PayFeeScreen> {
  late final Future<PaymentConfig> _cfg = PaymentService.config();
  final _form = GlobalKey<FormState>();
  final _roll = TextEditingController();
  final _name = TextEditingController();
  final _mobile = TextEditingController();
  int? _fee;
  int? _level;
  String? _session;
  int? _dept;
  int? _cls;

  @override
  void dispose() {
    _roll.dispose();
    _name.dispose();
    _mobile.dispose();
    super.dispose();
  }

  String _t(Opt o) => context.tr(o.bn, o.en);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        titleTextStyle: Theme.of(context)
            .appBarTheme
            .titleTextStyle
            ?.copyWith(color: Colors.white),
        centerTitle: true,
        title: Text(context.tr('আবেদন ফি', 'Application Fee')),
        actions: [
          IconButton(
            tooltip: context.tr('আমার পেমেন্ট', 'My payments'),
            icon: const Icon(Icons.receipt_long_rounded),
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MyPaymentsScreen())),
          ),
        ],
      ),
      body: FutureBuilder<PaymentConfig>(
        future: _cfg,
        builder: (context, snap) {
          final cfg = snap.data;
          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            ),
            child: cfg == null
                ? Center(
                    child: snap.hasError
                        ? Text(context.tr('ইন্টারনেট সংযোগ দেখুন',
                            'Check the internet connection'))
                        : const CircularProgressIndicator())
                : Column(children: [
                    Expanded(child: _formView(cfg)),
                    _bottomBar(cfg),
                  ]),
          );
        },
      ),
    );
  }

  Widget _formView(PaymentConfig cfg) {
    final levelSet = _level != null;
    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: AppColors.sky,
                  borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.price_change_rounded,
                  color: AppColors.primary, size: 30),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('আবেদন ফি প্রদান', 'Pay application fee'),
                        style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark)),
                    const SizedBox(height: 4),
                    Text(
                        context.tr(
                            'নিরাপদভাবে অনলাইনে আপনার আবেদন ফি পরিশোধ করুন।',
                            'Pay your application fee safely online.'),
                        style: const TextStyle(
                            color: AppColors.textSecondary, height: 1.35)),
                  ]),
            ),
          ]),
          const SizedBox(height: 22),
          _label(context.tr('ফি-এর তালিকা', 'Fee type')),
          _drop<int>(
            icon: Icons.list_alt_rounded,
            hint: context.tr('ফি নির্বাচন করুন', 'Select a fee'),
            value: _fee,
            items: [
              for (var i = 0; i < cfg.items.length; i++)
                (i, context.tr(cfg.items[i].bn, cfg.items[i].en))
            ],
            onChanged: (v) => setState(() => _fee = v),
          ),
          _label(context.tr('লেভেল', 'Level')),
          _drop<int>(
            icon: Icons.school_outlined,
            hint: context.tr('লেভেল নির্বাচন করুন', 'Select level'),
            value: _level,
            items: [
              for (var i = 0; i < kLevels.length; i++) (i, _t(kLevels[i]))
            ],
            onChanged: (v) => setState(() {
              _level = v;
              _dept = null;
              _cls = null;
            }),
          ),
          _label(context.tr('শিক্ষাবর্ষ', 'Session')),
          _drop<String>(
            icon: Icons.calendar_today_outlined,
            hint: context.tr('শিক্ষাবর্ষ নির্বাচন করুন', 'Select session'),
            value: _session,
            items: [
              for (final s in sessionList())
                (s, context.isBn ? toBnDigits(s) : s)
            ],
            onChanged: (v) => setState(() => _session = v),
          ),
          _label(context.tr('বিভাগ', 'Department')),
          _drop<int>(
            icon: Icons.account_tree_outlined,
            hint: context.tr('বিভাগ নির্বাচন করুন', 'Select department'),
            value: _dept,
            enabled: levelSet,
            items: levelSet
                ? [
                    for (var i = 0; i < kDepartments[_level]!.length; i++)
                      (i, _t(kDepartments[_level]![i]))
                  ]
                : const [],
            onChanged: (v) => setState(() => _dept = v),
          ),
          _label(context.tr('শ্রেণি', 'Class / Year')),
          _drop<int>(
            icon: Icons.class_outlined,
            hint: context.tr('শ্রেণি নির্বাচন করুন', 'Select class'),
            value: _cls,
            enabled: levelSet,
            items: levelSet
                ? [
                    for (var i = 0; i < kClasses[_level]!.length; i++)
                      (i, _t(kClasses[_level]![i]))
                  ]
                : const [],
            onChanged: (v) => setState(() => _cls = v),
          ),
          _label(context.tr(
              'কলেজ রোল / আবেদন আইডি', 'College roll / Application ID')),
          _text(
            _roll,
            icon: Icons.person_search_outlined,
            hint: context.tr('কলেজ রোল / আবেদন আইডি নম্বর লিখুন',
                'Enter roll / application ID'),
            max: 30,
          ),
          _label(context.tr('পূর্ণ নাম', 'Full name')),
          _text(
            _name,
            icon: Icons.verified_user_outlined,
            hint: context.tr('আপনার পূর্ণ নাম লিখুন', 'Enter your full name'),
            max: 80,
          ),
          _label(context.tr('মোবাইল নম্বর', 'Mobile number')),
          _text(
            _mobile,
            icon: Icons.phone_android_rounded,
            hint: context.tr(
                'আপনার মোবাইল নম্বর লিখুন', 'Enter your mobile number'),
            phone: true,
          ),
        ],
      ),
    );
  }

  Widget _label(String s) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child: Text(s,
            style: const TextStyle(
                fontSize: 13.5, color: AppColors.textSecondary)),
      );

  InputDecoration _deco(IconData icon, String hint, {bool enabled = true}) =>
      InputDecoration(
        prefixIcon: Icon(icon, color: AppColors.textSecondary, size: 21),
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFFA0AAB8), fontSize: 14),
        filled: true,
        fillColor: enabled ? Colors.white : const Color(0xFFEEF1F5),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE1E6EE))),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE1E6EE))),
        disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE1E6EE))),
      );

  String? _need(Object? v) => v == null || (v is String && v.trim().isEmpty)
      ? context.tr('এটি পূরণ করুন', 'Required')
      : null;

  Widget _drop<T>({
    required IconData icon,
    required String hint,
    required T? value,
    required List<(T, String)> items,
    required ValueChanged<T?> onChanged,
    bool enabled = true,
  }) =>
      DropdownButtonFormField<T>(
        value: value,
        isExpanded: true,
        menuMaxHeight: 380,
        borderRadius: BorderRadius.circular(12),
        icon: const Icon(Icons.keyboard_arrow_down_rounded),
        decoration: _deco(icon, hint, enabled: enabled),
        hint: Text(hint,
            style: const TextStyle(color: Color(0xFFA0AAB8), fontSize: 14)),
        validator: _need,
        items: [
          for (final (v, label) in items)
            DropdownMenuItem<T>(
                value: v, child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
        onChanged: enabled ? onChanged : null,
      );

  Widget _text(TextEditingController c,
          {required IconData icon,
          required String hint,
          int max = 20,
          bool phone = false}) =>
      TextFormField(
        controller: c,
        maxLength: phone ? 11 : max,
        keyboardType: phone ? TextInputType.phone : TextInputType.text,
        inputFormatters:
            phone ? [FilteringTextInputFormatter.digitsOnly] : null,
        decoration: _deco(icon, hint).copyWith(counterText: ''),
        validator: (v) {
          final need = _need(v);
          if (need != null) return need;
          if (phone && !RegExp(r'^01[3-9]\d{8}$').hasMatch(v!.trim())) {
            return context.tr('সঠিক ১১ সংখ্যার মোবাইল নম্বর দিন',
                'Enter a valid 11-digit mobile number');
          }
          return null;
        },
      );

  Widget _bottomBar(PaymentConfig cfg) {
    final amount = _fee == null ? 0 : cfg.items[_fee!].amount;
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 12, 16, 12 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(color: Colors.white, boxShadow: [
        BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, -3)),
      ]),
      child: Row(children: [
        Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr('ফি', 'Fee'),
                  style: const TextStyle(
                      fontSize: 12.5, color: AppColors.textSecondary)),
              Text(
                  '৳ ${formatNumber(amount, context.lang)}.${context.isBn ? '০০' : '00'}',
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark)),
            ]),
        const Spacer(),
        FilledButton(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () => _proceed(cfg),
          child: Text(
              context.tr('পেমেন্ট করতে এগিয়ে যান', 'Proceed to payment'),
              style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _proceed(PaymentConfig cfg) async {
    if (!_form.currentState!.validate()) {
      _snack(context.tr('সব ঘর পূরণ করুন।', 'Please fill in every field.'));
      return;
    }
    final item = cfg.items[_fee!];
    if (item.amount <= 0 || !cfg.hasNumber) {
      _snack(context.tr(
          'এই ফি-এর টাকা বা কলেজের পেমেন্ট নম্বর এখনো ঠিক করা হয়নি। হিসাব শাখায় যোগাযোগ করুন।',
          'This fee or the payment number is not set yet. Please contact the accounts office.'));
      return;
    }
    final details = <String, dynamic>{
      'type': 'application',
      'feeBn': item.bn,
      'feeEn': item.en,
      'amount': item.amount,
      'level': kLevels[_level!].bn,
      'session': _session,
      'department': kDepartments[_level]![_dept!].bn,
      'className': kClasses[_level]![_cls!].bn,
      'roll': _roll.text.trim(),
      'name': _name.text.trim(),
      'mobile': _mobile.text.trim(),
    };
    final done = await showModalBottomSheet<FeePayment>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => PaySheet(cfg: cfg, details: details),
    );
    if (done == null || !mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle_rounded,
            color: Color(0xFF169B47), size: 54),
        title: Text(ctx.tr('তথ্য জমা হয়েছে', 'Submitted')),
        content: Text(ctx.tr(
            'আপনার রেফারেন্স নম্বর: ${done.ref}\nহিসাব শাখা TrxID মিলিয়ে দেখে নিশ্চিত করবে। উপরের 🧾 আইকনে "আমার পেমেন্ট" থেকে অবস্থা দেখতে পারবেন।',
            'Your reference: ${done.ref}\nThe accounts office will check the TrxID. See the status under "My payments" (🧾 at the top).')),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ctx.tr('ঠিক আছে', 'OK'))),
        ],
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }
}

/// Mobile-banking step: shows the number, takes the sender number + TrxID.
class PaySheet extends StatefulWidget {
  const PaySheet({super.key, required this.cfg, required this.details});
  final PaymentConfig cfg;
  final Map<String, dynamic> details;

  @override
  State<PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends State<PaySheet> {
  late final _methods = [
    if (widget.cfg.bkash.isNotEmpty)
      ('bkash', 'বিকাশ', 'bKash', widget.cfg.bkash, const Color(0xFFE2136E)),
    if (widget.cfg.nagad.isNotEmpty)
      ('nagad', 'নগদ', 'Nagad', widget.cfg.nagad, const Color(0xFFEC1C24)),
    if (widget.cfg.rocket.isNotEmpty)
      ('rocket', 'রকেট', 'Rocket', widget.cfg.rocket, const Color(0xFF8C3494)),
  ];
  late var _m = _methods.first;
  final _sender = TextEditingController();
  final _trx = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _sender.dispose();
    _trx.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final sender = _sender.text.trim();
    final trx = _trx.text.trim().toUpperCase();
    if (!RegExp(r'^01[3-9]\d{8}$').hasMatch(sender) ||
        !RegExp(r'^[A-Z0-9]{6,20}$').hasMatch(trx)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.tr(
              'যে নম্বর থেকে টাকা পাঠিয়েছেন সেটি ও সঠিক TrxID দিন।',
              'Enter the sending number and a valid TrxID.'))));
      return;
    }
    setState(() => _busy = true);
    try {
      final p = await PaymentService.submit({
        ...widget.details,
        'method': _m.$1,
        'sender': sender,
        'trxId': trx,
      });
      if (mounted) Navigator.pop(context, p);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.tr(
              'জমা দেওয়া যায়নি, ইন্টারনেট দেখে আবার চেষ্টা করুন।',
              'Could not submit. Check the internet and try again.'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final amount = widget.details['amount'] as int;
    final amountText = '৳ ${formatNumber(amount, context.lang)}';
    final name = context.tr(_m.$2, _m.$3);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.tr('পেমেন্ট করুন', 'Make the payment'),
                style:
                    const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
                '${widget.details[context.isBn ? 'feeBn' : 'feeEn']} · $amountText',
                style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 14),
            Wrap(spacing: 8, children: [
              for (final m in _methods)
                ChoiceChip(
                  label: Text(context.tr(m.$2, m.$3)),
                  selected: _m == m,
                  selectedColor: m.$5.withValues(alpha: 0.15),
                  onSelected: (_) => setState(() => _m = m),
                ),
            ]),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _m.$5.withValues(alpha: 0.07),
                border: Border.all(color: _m.$5.withValues(alpha: 0.4)),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  context.tr('কলেজের $name নম্বর',
                                      'College $name number'),
                                  style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary)),
                              Text(_m.$4,
                                  style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: _m.$5,
                                      letterSpacing: 1)),
                            ]),
                      ),
                      OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: _m.$4));
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(context.tr(
                                  'নম্বর কপি হয়েছে', 'Number copied'))));
                        },
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: Text(context.tr('কপি', 'Copy')),
                      ),
                    ]),
                    const SizedBox(height: 10),
                    Text(
                        context.tr(
                            '১. $name অ্যাপ থেকে উপরের নম্বরে $amountText পাঠান (${widget.cfg.noteBn.isEmpty ? 'পেমেন্ট / সেন্ড মানি' : widget.cfg.noteBn})।\n২. মেসেজে পাওয়া TrxID নিচে লিখে জমা দিন।',
                            '1. Send $amountText to the number above from $name.\n2. Enter the TrxID from the SMS below and submit.'),
                        style: const TextStyle(height: 1.45)),
                  ]),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _sender,
              keyboardType: TextInputType.phone,
              maxLength: 11,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                counterText: '',
                prefixIcon: const Icon(Icons.phone_android_rounded),
                labelText:
                    context.tr('যে নম্বর থেকে পাঠিয়েছেন', 'Sent from number'),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _trx,
              maxLength: 20,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                counterText: '',
                prefixIcon: const Icon(Icons.tag_rounded),
                labelText: 'TrxID',
                hintText: context.tr('যেমন: 9JK4ABC12X', 'e.g. 9JK4ABC12X'),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12))),
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : Text(context.tr('জমা দিন', 'Submit'),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Status chip shared by the student's list and the staff screen.
class PaymentStatusChip extends StatelessWidget {
  const PaymentStatusChip({super.key, required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final (IconData i, Color c, String l) = switch (status) {
      'verified' => (
          Icons.check_circle_rounded,
          const Color(0xFF169B47),
          context.tr('পরিশোধ নিশ্চিত', 'Verified')
        ),
      'rejected' => (
          Icons.cancel_rounded,
          Colors.red.shade700,
          context.tr('মেলেনি', 'Not matched')
        ),
      _ => (
          Icons.hourglass_top_rounded,
          const Color(0xFFD9822B),
          context.tr('যাচাই চলছে', 'Checking')
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
          color: c.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(i, size: 16, color: c),
        const SizedBox(width: 4),
        Text(l,
            style: TextStyle(
                fontSize: 12.5, color: c, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class MyPaymentsScreen extends StatefulWidget {
  const MyPaymentsScreen({super.key});

  @override
  State<MyPaymentsScreen> createState() => _MyPaymentsScreenState();
}

class _MyPaymentsScreenState extends State<MyPaymentsScreen> {
  late Future<List<FeePayment>> _f = PaymentService.mine();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(context.tr('আমার পেমেন্ট', 'My payments')),
          actions: [
            IconButton(
                onPressed: () => setState(() => _f = PaymentService.mine()),
                icon: const Icon(Icons.refresh_rounded)),
          ],
        ),
        body: FutureBuilder<List<FeePayment>>(
          future: _f,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final list = snap.data ?? const <FeePayment>[];
            if (list.isEmpty) {
              return Center(
                  child: Text(
                      snap.hasError
                          ? context.tr(
                              'ইন্টারনেট সংযোগ দেখুন', 'Check the internet')
                          : context.tr(
                              'এখনো কোনো পেমেন্ট নেই', 'No payments yet'),
                      style: const TextStyle(color: AppColors.textSecondary)));
            }
            return ListView(
              padding: const EdgeInsets.all(12),
              children: [
                for (final p in list)
                  Card(
                    child: ListTile(
                      title: Text(p.s('feeBn')),
                      subtitle: Text(
                          '৳ ${formatNumber(p.amount, context.lang)} · TrxID ${p.s('trxId')}\n'
                          '${context.tr('রেফারেন্স', 'Ref')}: ${p.ref}'
                          '${p.createdAt == null ? '' : ' · ${formatDate(p.createdAt!, context.lang)}'}'),
                      isThreeLine: true,
                      trailing: PaymentStatusChip(status: p.status),
                    ),
                  ),
              ],
            );
          },
        ),
      );
}
