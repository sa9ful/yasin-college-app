import 'package:flutter/material.dart';

import '../../auth/auth_service.dart';
import '../../core/app_colors.dart';
import '../../core/language.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/college_info.dart';
import '../../widgets/form_kit.dart';
import 'admin_home_screen.dart';

/// Staff sign-in. If no Super Admin exists yet, offers first-time setup.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _hidePassword = true;
  bool? _setupDone;
  bool _setupMode = false;
  bool _remember = true;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final saved = p.getString('login_email');
      if (saved != null && mounted && _email.text.isEmpty) {
        setState(() => _email.text = saved);
      }
    }).catchError((_) {});
    if (AuthService.firebaseReady) {
      AuthService.instance.isSetupDone().then((v) {
        if (mounted) setState(() => _setupDone = v);
      }).catchError((_) {});
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final bn = context.isBn;
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      if (_setupMode) {
        await AuthService.instance.createFirstSuperAdmin(
          name: _name.text,
          email: _email.text,
          password: _password.text,
        );
      } else {
        await AuthService.instance.signIn(_email.text, _password.text);
      }
      final prefs = await SharedPreferences.getInstance();
      if (_remember) {
        await prefs.setString('login_email', _email.text.trim());
      } else {
        await prefs.remove('login_email');
      }
      nav.pushReplacement(
          MaterialPageRoute(builder: (_) => const AdminHomeScreen()));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(authErrorText(e, bn))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgot() async {
    final bn = context.isBn;
    final messenger = ScaffoldMessenger.of(context);
    if (_email.text.trim().isEmpty) {
      messenger.showSnackBar(SnackBar(
          content: Text(bn ? 'আগে ইমেইল লিখুন' : 'Enter your email first')));
      return;
    }
    try {
      await AuthService.instance.sendPasswordReset(_email.text);
      messenger.showSnackBar(SnackBar(
          content: Text(bn
              ? 'পাসওয়ার্ড বদলানোর লিংক ইমেইলে পাঠানো হয়েছে'
              : 'Password reset link sent to your email')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(authErrorText(e, bn))));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!AuthService.firebaseReady) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('স্টাফ লগইন', 'Staff Login'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              context.tr(
                  'সার্ভারের সাথে সংযোগ নেই। ইন্টারনেট চালু করে অ্যাপটি আবার খুলুন।',
                  'Not connected to the server. Turn on internet and reopen the app.'),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    return BluePage(
      title: _setupMode ? context.tr('প্রথমবার সেটআপ', 'First-time setup') : '',
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 34, 24, 32),
          children: [
            Center(
              child: Container(
                width: 112,
                height: 112,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F2F6),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Image.asset('assets/images/logo.png'),
              ),
            ),
            const SizedBox(height: 20),
            Text(context.tr('স্বাগতম', 'Welcome'),
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(context.tr(CollegeInfo.nameBn, CollegeInfo.nameEn),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827))),
            const SizedBox(height: 6),
            Text(
              _setupMode
                  ? context.tr(
                      'এই অ্যাকাউন্টটি হবে সুপার অ্যাডমিন। পরে এখান থেকেই অন্য শিক্ষক ও হিসাবরক্ষকের অ্যাকাউন্ট খুলতে পারবেন।',
                      'This account becomes the Super Admin. You can then add teachers and the accountant.')
                  : context.tr('শিক্ষক, হিসাবরক্ষক ও অ্যাডমিনদের লগইন',
                      'Login for teachers, accountant and admins'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 13.5),
            ),
            const SizedBox(height: 26),
            if (_setupMode) ...[
              FieldLabel(context.tr('আপনার নাম', 'Your name')),
              KitText(
                controller: _name,
                icon: Icons.person_outline_rounded,
                hint: context.tr('আপনার নাম লিখুন', 'Enter your name'),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? context.tr('নাম লিখুন', 'Enter a name')
                    : null,
              ),
            ],
            FieldLabel(context.tr('ইমেইল', 'Email')),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: kitDecoration(Icons.person_outline_rounded,
                  context.tr('আপনার ইমেইল দিন', 'Enter your email')),
              validator: (v) => (v ?? '').contains('@')
                  ? null
                  : context.tr('সঠিক ইমেইল লিখুন', 'Enter a valid email'),
            ),
            FieldLabel(context.tr('পাসওয়ার্ড', 'Password')),
            TextFormField(
              controller: _password,
              obscureText: _hidePassword,
              autofillHints: const [AutofillHints.password],
              decoration: kitDecoration(
                      Icons.lock_outline_rounded,
                      context.tr(
                          'আপনার পাসওয়ার্ড লিখুন', 'Enter your password'))
                  .copyWith(
                suffixIcon: IconButton(
                  icon: Icon(_hidePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined),
                  onPressed: () =>
                      setState(() => _hidePassword = !_hidePassword),
                ),
              ),
              validator: (v) => (v ?? '').length < 6
                  ? context.tr('কমপক্ষে ৬ অক্ষর', 'At least 6 characters')
                  : null,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 8),
            if (!_setupMode)
              InkWell(
                onTap: () => setState(() => _remember = !_remember),
                child: Row(children: [
                  Checkbox(
                    value: _remember,
                    onChanged: (v) => setState(() => _remember = v ?? true),
                  ),
                  Text(context.tr('আমাকে মনে রাখুন', 'Remember me'),
                      style: const TextStyle(fontSize: 15)),
                ]),
              ),
            const SizedBox(height: 16),
            GradientButton(
              label: _setupMode
                  ? context.tr('সুপার অ্যাডমিন তৈরি করুন', 'Create Super Admin')
                  : context.tr('লগইন', 'Log in'),
              busy: _busy,
              onPressed: _submit,
            ),
            const SizedBox(height: 10),
            if (!_setupMode)
              TextButton(
                onPressed: _forgot,
                child: Text(
                    context.tr('পাসওয়ার্ড ভুলে গেছেন?', 'Forgot password?'),
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            if (_setupDone == false && !_setupMode) ...[
              const Divider(height: 32),
              OutlinedButton.icon(
                onPressed: () => setState(() => _setupMode = true),
                icon: const Icon(Icons.admin_panel_settings_rounded),
                label: Text(context.tr('প্রথমবার সেটআপ: সুপার অ্যাডমিন তৈরি',
                    'First-time setup: create Super Admin')),
              ),
            ],
            if (_setupMode)
              TextButton(
                onPressed: () => setState(() => _setupMode = false),
                child: Text(context.tr('লগইনে ফিরে যান', 'Back to login')),
              ),
          ],
        ),
      ),
    );
  }
}
