import 'package:flutter/material.dart';

import '../../core/language.dart';
import '../../data/admission_service.dart';
import '../../models/notice.dart';
import '../../widgets/form_kit.dart';
import '../notices_screen.dart';
import 'admission_form_doc.dart';

/// "ফর্ম ডাউনলোড": the student's own admission form by roll + mobile.
class FormDownloadScreen extends StatefulWidget {
  const FormDownloadScreen({super.key});

  @override
  State<FormDownloadScreen> createState() => _FormDownloadScreenState();
}

class _FormDownloadScreenState extends State<FormDownloadScreen> {
  final _form = GlobalKey<FormState>();
  final _roll = TextEditingController();
  final _mobile = TextEditingController();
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
    final none = context.tr('এই রোল ও মোবাইলে কোনো আবেদন পাওয়া যায়নি।',
        'No application found for this roll and mobile.');
    final err = context.tr('ইন্টারনেট সংযোগ দেখুন।', 'Check the internet.');
    try {
      final a = await AdmissionService.find(_roll.text, _mobile.text);
      if (a == null) {
        messenger.showSnackBar(SnackBar(content: Text(none)));
      } else {
        nav.push(
            MaterialPageRoute(builder: (_) => AdmissionFormDoc(admission: a)));
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(err)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => BluePage(
        title: context.tr('ফর্ম ডাউনলোড', 'Form Download'),
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
            children: [
              PageHeader(
                icon: Icons.request_quote_outlined,
                title: context.tr('আবেদন ফর্ম ডাউনলোড করুন',
                    'Download your application form'),
                subtitle: context.tr(
                    'ফর্মটি ডাউনলোড করতে আপনার শিক্ষাগত বিবরণ দিন',
                    'Give your details to download the form'),
              ),
              const SizedBox(height: 26),
              FieldBox(children: [
                FieldLabel(context.tr('ভর্তি রোল', 'Admission roll')),
                KitText(
                  controller: _roll,
                  icon: Icons.account_box_outlined,
                  hint: context.tr('ভর্তি রোল লিখুন', 'Enter admission roll'),
                  maxLength: 20,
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
              ]),
              const SizedBox(height: 26),
              GradientButton(
                label: context.tr('ফর্ম ডাউনলোড', 'Download form'),
                icon: Icons.cloud_download_outlined,
                busy: _busy,
                onPressed: _go,
              ),
              const SizedBox(height: 18),
              Center(
                child: TextButton.icon(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) =>
                          const NoticesScreen(kind: NoticeKind.form))),
                  icon: const Icon(Icons.folder_open_rounded),
                  label: Text(context.tr(
                      'কলেজের অন্যান্য ফর্ম', 'Other college forms')),
                ),
              ),
            ],
          ),
        ),
      );
}
