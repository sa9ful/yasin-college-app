import 'package:flutter/material.dart';

import '../../core/language.dart';
import '../../data/payment_service.dart';
import '../../widgets/form_kit.dart';
import 'invoice_doc.dart';

/// "ইনভয়েস চেক": receipt of verified payments by roll + mobile + fee type.
class InvoiceCheckScreen extends StatefulWidget {
  const InvoiceCheckScreen({super.key});

  @override
  State<InvoiceCheckScreen> createState() => _InvoiceCheckScreenState();
}

class _InvoiceCheckScreenState extends State<InvoiceCheckScreen> {
  final _form = GlobalKey<FormState>();
  final _roll = TextEditingController();
  final _mobile = TextEditingController();
  String _type = 'application';
  bool _busy = false;

  @override
  void dispose() {
    _roll.dispose();
    _mobile.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final none = context.tr(
        'কোনো নিশ্চিত পেমেন্ট পাওয়া যায়নি। পেমেন্ট করে থাকলে হিসাব শাখার যাচাইয়ের জন্য অপেক্ষা করুন।',
        'No confirmed payment found. If you paid, please wait for the accounts office to confirm.');
    final err = context.tr('ইন্টারনেট সংযোগ দেখুন।', 'Check the internet.');
    final typeBn = _type == 'admission' ? 'ভর্তি ফি' : 'আবেদন ফি';
    try {
      final items =
          await PaymentService.invoice(_type, _roll.text, _mobile.text);
      if (items.isEmpty) {
        messenger.showSnackBar(SnackBar(
            content: Text(none), duration: const Duration(seconds: 6)));
      } else {
        nav.push(MaterialPageRoute(
            builder: (_) => InvoiceDoc(items: items, typeBn: typeBn)));
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(err)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => BluePage(
        title: context.tr('ইনভয়েস চেক', 'Invoice Check'),
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
            children: [
              PageHeader(
                icon: Icons.request_quote_outlined,
                title: context.tr(
                    'আপনার ইনভয়েস ডাউনলোড করুন', 'Download your invoice'),
                subtitle: context.tr(
                    'ইনভয়েস ডাউনলোড করতে আপনার পেমেন্টের বিবরণ দিন',
                    'Give your payment details to download the invoice'),
              ),
              const SizedBox(height: 26),
              FieldBox(children: [
                FieldLabel(context.tr('ভর্তি রোল', 'Admission roll')),
                KitText(
                  controller: _roll,
                  icon: Icons.account_box_outlined,
                  hint: context.tr('ভর্তি রোল লিখুন', 'Enter admission roll'),
                  maxLength: 30,
                  validator: (v) =>
                      requiredField(v, context.tr('রোল দিন', 'Enter roll')),
                ),
                FieldLabel(context.tr('মোবাইল নম্বর', 'Mobile number')),
                KitText(
                  controller: _mobile,
                  icon: Icons.smartphone_rounded,
                  hint: context.tr('মোবাইল নম্বর লিখুন', 'Enter mobile number'),
                  digits: true,
                  maxLength: 11,
                  keyboard: TextInputType.phone,
                  validator: (v) => mobileRe.hasMatch((v ?? '').trim())
                      ? null
                      : context.tr(
                          'সঠিক মোবাইল নম্বর দিন', 'Enter a valid mobile'),
                ),
                FieldLabel(context.tr('ইনভয়েস ফি-এর ধরন', 'Invoice fee type')),
                RadioGroupRow(
                  value: _type,
                  options: [
                    ('application', context.tr('আবেদন ফি', 'Application fee')),
                    ('admission', context.tr('ভর্তি ফি', 'Admission fee')),
                  ],
                  onChanged: (v) => setState(() => _type = v),
                ),
              ]),
              const SizedBox(height: 26),
              GradientButton(
                label: context.tr('ইনভয়েস ডাউনলোড', 'Download invoice'),
                icon: Icons.file_download_outlined,
                busy: _busy,
                onPressed: _go,
              ),
            ],
          ),
        ),
      );
}

class RadioGroupRow extends StatelessWidget {
  const RadioGroupRow(
      {super.key,
      required this.value,
      required this.options,
      required this.onChanged});
  final String value;
  final List<(String, String)> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Row(children: [
        for (final (v, label) in options)
          Expanded(
            child: InkWell(
              onTap: () => onChanged(v),
              child: Row(children: [
                Radio<String>(
                  value: v,
                  groupValue: value,
                  onChanged: (x) => onChanged(x!),
                ),
                Flexible(
                    child: Text(label, style: const TextStyle(fontSize: 15))),
              ]),
            ),
          ),
      ]);
}
