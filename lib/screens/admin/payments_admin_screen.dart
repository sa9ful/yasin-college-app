import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../auth/auth_service.dart';
import '../../core/app_colors.dart';
import '../../core/language.dart';
import '../../data/payment_service.dart';
import '../payfee/pay_fee_screen.dart' show PaymentStatusChip;

/// Accountant / Super Admin: check TrxIDs and mark payments.
class PaymentsAdminScreen extends StatefulWidget {
  const PaymentsAdminScreen({super.key});

  @override
  State<PaymentsAdminScreen> createState() => _PaymentsAdminScreenState();
}

class _PaymentsAdminScreenState extends State<PaymentsAdminScreen> {
  String _status = 'pending';
  late Future<List<FeePayment>> _f = PaymentService.list(_status);
  String _q = '';

  void _reload() => setState(() => _f = PaymentService.list(_status));

  Future<void> _set(FeePayment p, String status) async {
    try {
      await PaymentService.setStatus(
          p, status, AuthService.instance.currentUser.value?.uid ?? '');
      _reload();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              context.tr('হয়নি, আবার চেষ্টা করুন।', 'Failed, try again.'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('আবেদন ফি পেমেন্ট', 'Fee payments')),
        actions: [
          IconButton(
            tooltip: context.tr('ফি ও নম্বর', 'Fees & numbers'),
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const PaymentSettingsScreen())),
          ),
          IconButton(
              onPressed: _reload, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
          child: SegmentedButton<String>(
            segments: [
              ButtonSegment(
                  value: 'pending',
                  label: Text(context.tr('যাচাই বাকি', 'Pending'))),
              ButtonSegment(
                  value: 'verified',
                  label: Text(context.tr('নিশ্চিত', 'Verified'))),
              ButtonSegment(
                  value: 'rejected',
                  label: Text(context.tr('মেলেনি', 'Rejected'))),
            ],
            selected: {_status},
            onSelectionChanged: (v) {
              _status = v.first;
              _reload();
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: context.tr('TrxID, রোল, নাম বা মোবাইল দিয়ে খুঁজুন',
                  'Search TrxID, roll, name, mobile'),
              isDense: true,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onChanged: (v) => setState(() => _q = v.trim().toUpperCase()),
          ),
        ),
        Expanded(
          child: FutureBuilder<List<FeePayment>>(
            future: _f,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return Center(
                    child: Text(context.tr('আনা যায়নি', 'Could not load')));
              }
              final list = snap.data!
                  .where((p) =>
                      _q.isEmpty ||
                      [
                        p.s('trxId'),
                        p.s('roll'),
                        p.s('name'),
                        p.s('mobile'),
                        p.ref
                      ].any((x) => x.toUpperCase().contains(_q)))
                  .toList();
              if (list.isEmpty) {
                return Center(
                    child: Text(context.tr('কিছু নেই', 'Nothing here'),
                        style:
                            const TextStyle(color: AppColors.textSecondary)));
              }
              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: list.length,
                itemBuilder: (_, i) => _card(list[i]),
              );
            },
          ),
        ),
      ]),
    );
  }

  Widget _card(FeePayment p) {
    const method = {'bkash': 'বিকাশ', 'nagad': 'নগদ', 'rocket': 'রকেট'};
    Widget row(String k, String v, {bool copy = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 1.5),
          child: Row(children: [
            SizedBox(
                width: 96,
                child: Text(k,
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textSecondary))),
            Expanded(child: Text(v, style: const TextStyle(fontSize: 14))),
            if (copy)
              InkWell(
                onTap: () => Clipboard.setData(ClipboardData(text: v)),
                child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.copy_rounded, size: 16)),
              ),
          ]),
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text(p.s('feeBn'),
                    style: const TextStyle(
                        fontSize: 15.5, fontWeight: FontWeight.w700)),
              ),
              PaymentStatusChip(status: p.status),
            ]),
            const SizedBox(height: 6),
            row('টাকা', '৳ ${formatNumber(p.amount, AppLang.bn)}'),
            row('মাধ্যম', method[p.s('method')] ?? p.s('method')),
            row('TrxID', p.s('trxId'), copy: true),
            row('পাঠানো নম্বর', p.s('sender')),
            row('নাম', p.s('name')),
            row('রোল/আইডি', p.s('roll')),
            row('মোবাইল', p.s('mobile')),
            row('শ্রেণি',
                '${p.s('level')}, ${p.s('department')}, ${p.s('className')}, ${toBnDigits(p.s('session'))}'),
            row('রেফারেন্স', p.ref),
            if (p.createdAt != null)
              row('সময়', formatDate(p.createdAt!, AppLang.bn)),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              if (p.status != 'rejected')
                TextButton.icon(
                  onPressed: () => _set(p, 'rejected'),
                  icon: Icon(Icons.cancel_outlined, color: Colors.red.shade700),
                  label: Text('মেলেনি',
                      style: TextStyle(color: Colors.red.shade700)),
                ),
              if (p.status != 'verified')
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF169B47)),
                  onPressed: () => _set(p, 'verified'),
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('নিশ্চিত'),
                ),
            ]),
          ],
        ),
      ),
    );
  }
}

/// Fee names, amounts and the college's bKash / Nagad / Rocket numbers.
class PaymentSettingsScreen extends StatefulWidget {
  const PaymentSettingsScreen({super.key});

  @override
  State<PaymentSettingsScreen> createState() => _PaymentSettingsScreenState();
}

class _PaymentSettingsScreenState extends State<PaymentSettingsScreen> {
  final _bkash = TextEditingController();
  final _nagad = TextEditingController();
  final _rocket = TextEditingController();
  final _note = TextEditingController();
  final _adm = List.generate(4, (_) => TextEditingController());
  final List<
          (TextEditingController, TextEditingController, TextEditingController)>
      _items = [];
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    PaymentService.config().then((c) {
      _bkash.text = c.bkash;
      _nagad.text = c.nagad;
      _rocket.text = c.rocket;
      _note.text = c.noteBn;
      for (var i = 0; i < 4; i++) {
        _adm[i].text = c.admissionFees[i] == 0 ? '' : '${c.admissionFees[i]}';
      }
      for (final i in c.items) {
        _add(i);
      }
      if (mounted) setState(() => _loading = false);
    }).catchError((_) {
      for (final i in PaymentConfig.defaults.items) {
        _add(i);
      }
      if (mounted) setState(() => _loading = false);
    });
  }

  void _add([FeeItem? i]) => _items.add((
        TextEditingController(text: i?.bn ?? ''),
        TextEditingController(text: i?.en ?? ''),
        TextEditingController(
            text: (i?.amount ?? 0) == 0 ? '' : '${i!.amount}'),
      ));

  Future<void> _save() async {
    final items = [
      for (final (bn, en, amt) in _items)
        if (bn.text.trim().isNotEmpty)
          FeeItem(
              bn.text.trim(),
              en.text.trim().isEmpty ? bn.text.trim() : en.text.trim(),
              int.tryParse(amt.text.trim()) ?? 0)
    ];
    setState(() => _saving = true);
    try {
      await PaymentService.saveConfig(PaymentConfig(
        items: items,
        bkash: _bkash.text,
        nagad: _nagad.text,
        rocket: _rocket.text,
        noteBn: _note.text,
        admissionFees: [for (final c in _adm) int.tryParse(c.text.trim()) ?? 0],
      ));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('সংরক্ষণ হয়েছে')));
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('সংরক্ষণ হয়নি, আবার চেষ্টা করুন')));
    }
  }

  InputDecoration _d(String l, {String? hint}) => InputDecoration(
      labelText: l,
      hintText: hint,
      isDense: true,
      border: const OutlineInputBorder());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ফি ও পেমেন্ট নম্বর')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saving || _loading ? null : _save,
        icon: const Icon(Icons.save_rounded),
        label: const Text('সংরক্ষণ'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                const Text(
                    'কলেজের মোবাইল ব্যাংকিং নম্বর (যেটা খালি রাখবেন সেটা দেখাবে না)',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                for (final (c, l) in [
                  (_bkash, 'বিকাশ নম্বর'),
                  (_nagad, 'নগদ নম্বর'),
                  (_rocket, 'রকেট নম্বর'),
                ]) ...[
                  TextField(
                      controller: c,
                      keyboardType: TextInputType.phone,
                      decoration: _d(l)),
                  const SizedBox(height: 10),
                ],
                TextField(
                    controller: _note,
                    decoration: _d('কোন অপশনে পাঠাবে',
                        hint: 'যেমন: পেমেন্ট অপশন, রেফারেন্সে রোল লিখুন')),
                const SizedBox(height: 22),
                const Text('ভর্তি ফি (লেভেল অনুযায়ী)',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                for (var i = 0; i < 4; i++) ...[
                  TextField(
                    controller: _adm[i],
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: _d('${const [
                      'উচ্চ মাধ্যমিক',
                      'ডিগ্রি (পাস)',
                      'অনার্স',
                      'মাস্টার্স'
                    ][i]} ভর্তি ফি (টাকা)'),
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 12),
                const Text('আবেদন ফি-এর তালিকা ও টাকা',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                const Text(
                    'টাকা ০ বা খালি থাকলে শিক্ষার্থী ওই ফি দিতে পারবে না।',
                    style: TextStyle(color: AppColors.textSecondary)),
                const SizedBox(height: 10),
                for (var i = 0; i < _items.length; i++)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
                      child: Row(children: [
                        Expanded(
                          child: Column(children: [
                            TextField(
                                controller: _items[i].$1,
                                decoration: _d('নাম (বাংলা)')),
                            const SizedBox(height: 8),
                            Row(children: [
                              Expanded(
                                  flex: 3,
                                  child: TextField(
                                      controller: _items[i].$2,
                                      decoration: _d('Name (English)'))),
                              const SizedBox(width: 8),
                              Expanded(
                                  flex: 2,
                                  child: TextField(
                                      controller: _items[i].$3,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly
                                      ],
                                      decoration: _d('টাকা'))),
                            ]),
                          ]),
                        ),
                        IconButton(
                          tooltip: 'মুছুন',
                          onPressed: () => setState(() => _items.removeAt(i)),
                          icon: Icon(Icons.delete_outline_rounded,
                              color: Colors.red.shade700),
                        ),
                      ]),
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: () => setState(_add),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('নতুন ফি যোগ করুন'),
                ),
              ],
            ),
    );
  }
}
