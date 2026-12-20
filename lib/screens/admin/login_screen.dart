import 'package:flutter/material.dart';

import '../../auth/auth_service.dart';
import '../../core/app_colors.dart';
import '../../core/language.dart';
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

  @override
  void initState() {
    super.initState();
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
    return Scaffold(
      appBar: AppBar(
        title: Text(_setupMode
            ? context.tr('প্রথমবার সেটআপ', 'First-time setup')
            : context.tr('স্টাফ লগইন', 'Staff Login')),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            Center(
                child: Image.asset('assets/images/logo.png',
                    width: 96, height: 96)),
            const SizedBox(height: 12),
            Text(
              _setupMode
                  ? context.tr(
                      'এই অ্যাকাউন্টটি হবে সুপার অ্যাডমিন। পরে এখান থেকেই অন্য শিক্ষক ও হিসাবরক্ষকের অ্যাকাউন্ট খুলতে পারবেন।',
                      'This account becomes the Super Admin. You can then add teachers and the accountant.')
                  : context.tr('শিক্ষক, হিসাবরক্ষক ও অ্যাডমিনদের জন্য',
                      'For teachers, accountant and admins'),
              textAlign: TextAlign.center,
              style:
                  const TextStyle(color: AppColors.textSecondary, fontSize: 15),
            ),
            const SizedBox(height: 24),
            if (_setupMode) ...[
              TextFormField(
                controller: _name,
                decoration: InputDecoration(
                  labelText: context.tr('আপনার নাম', 'Your name'),
                  prefixIcon: const Icon(Icons.person_rounded),
                ),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? context.tr('নাম লিখুন', 'Enter a name')
                    : null,
              ),
              const SizedBox(height: 14),
            ],
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(
                labelText: context.tr('ইমেইল', 'Email'),
                prefixIcon: const Icon(Icons.email_rounded),
              ),
              validator: (v) => (v ?? '').contains('@')
                  ? null
                  : context.tr('সঠিক ইমেইল লিখুন', 'Enter a valid email'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _password,
              obscureText: _hidePassword,
              autofillHints: const [AutofillHints.password],
              decoration: InputDecoration(
                labelText: context.tr('পাসওয়ার্ড', 'Password'),
                prefixIcon: const Icon(Icons.lock_rounded),
                suffixIcon: IconButton(
                  icon: Icon(_hidePassword
                      ? Icons.visibility_rounded
                      : Icons.visibility_off_rounded),
                  onPressed: () =>
                      setState(() => _hidePassword = !_hidePassword),
                ),
              ),
              validator: (v) => (v ?? '').length < 6
                  ? context.tr('কমপক্ষে ৬ অক্ষর', 'At least 6 characters')
                  : null,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 22),
            FilledButton(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.4, color: Colors.white))
                  : Text(
                      _setupMode
                          ? context.tr(
                              'সুপার অ্যাডমিন তৈরি করুন', 'Create Super Admin')
                          : context.tr('লগইন', 'Log in'),
                      style: const TextStyle(fontSize: 17),
                    ),
            ),
            if (!_setupMode)
              TextButton(
                onPressed: _forgot,
                child: Text(
                    context.tr('পাসওয়ার্ড ভুলে গেছেন?', 'Forgot password?')),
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
