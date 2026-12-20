import 'package:flutter/material.dart';

import '../../auth/auth_service.dart';
import '../../core/app_colors.dart';
import '../../core/language.dart';
import '../../models/app_user.dart';

/// Super Admin: add staff, change roles, turn accounts off and on.
class StaffScreen extends StatelessWidget {
  const StaffScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bn = context.isBn;
    final me = AuthService.instance.currentUser.value;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('ব্যবহারকারী', 'Users'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showDialog(
            context: context, builder: (_) => const _AddStaffDialog()),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(context.tr('নতুন ব্যবহারকারী', 'Add user')),
      ),
      body: StreamBuilder<List<AppUser>>(
        stream: AuthService.instance.watchStaff(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text(authErrorText(snap.error!, bn)));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              for (final u in snap.data!)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            u.active ? AppColors.sky : const Color(0xFFEDEDED),
                        child: Icon(
                          u.role == UserRole.superAdmin
                              ? Icons.admin_panel_settings_rounded
                              : u.role == UserRole.accountant
                                  ? Icons.account_balance_wallet_rounded
                                  : Icons.school_rounded,
                          color: u.active
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                      ),
                      title: Text(u.name,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(
                        '${bn ? u.role.bn : u.role.en}\n${u.email}${u.active ? '' : (bn ? '  •  বন্ধ' : '  •  disabled')}',
                      ),
                      isThreeLine: true,
                      trailing: u.uid == me?.uid
                          ? null
                          : PopupMenuButton<String>(
                              onSelected: (v) async {
                                final messenger = ScaffoldMessenger.of(context);
                                try {
                                  if (v == 'toggle') {
                                    await AuthService.instance
                                        .updateStaff(u.uid, active: !u.active);
                                  } else {
                                    await AuthService.instance.updateStaff(
                                        u.uid,
                                        role: UserRole.fromName(v));
                                  }
                                } catch (e) {
                                  messenger.showSnackBar(SnackBar(
                                      content: Text(authErrorText(e, bn))));
                                }
                              },
                              itemBuilder: (_) => [
                                for (final r in UserRole.values)
                                  if (r != u.role)
                                    PopupMenuItem(
                                      value: r.name,
                                      child: Text(bn
                                          ? 'ভূমিকা: ${r.bn}'
                                          : 'Role: ${r.en}'),
                                    ),
                                PopupMenuItem(
                                  value: 'toggle',
                                  child: Text(u.active
                                      ? context.tr('অ্যাকাউন্ট বন্ধ করুন',
                                          'Disable account')
                                      : context.tr('অ্যাকাউন্ট চালু করুন',
                                          'Enable account')),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _AddStaffDialog extends StatefulWidget {
  const _AddStaffDialog();

  @override
  State<_AddStaffDialog> createState() => _AddStaffDialogState();
}

class _AddStaffDialogState extends State<_AddStaffDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  UserRole _role = UserRole.intermediateTeacher;
  bool _busy = false;

  Future<void> _create() async {
    if (!_form.currentState!.validate()) return;
    final bn = context.isBn;
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await AuthService.instance.createStaff(
        name: _name.text,
        email: _email.text,
        password: _password.text,
        role: _role,
      );
      nav.pop();
      messenger.showSnackBar(SnackBar(
          content: Text(bn
              ? 'অ্যাকাউন্ট তৈরি হয়েছে। ইমেইল ও পাসওয়ার্ড ওই শিক্ষককে জানিয়ে দিন।'
              : 'Account created. Share the email and password with them.')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(authErrorText(e, bn))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bn = context.isBn;
    return AlertDialog(
      title: Text(context.tr('নতুন ব্যবহারকারী', 'New user')),
      content: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
              controller: _name,
              decoration: InputDecoration(labelText: context.tr('নাম', 'Name')),
              validator: (v) => (v ?? '').trim().isEmpty
                  ? context.tr('নাম লিখুন', 'Enter a name')
                  : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration:
                  InputDecoration(labelText: context.tr('ইমেইল', 'Email')),
              validator: (v) => (v ?? '').contains('@')
                  ? null
                  : context.tr('সঠিক ইমেইল লিখুন', 'Enter a valid email'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _password,
              decoration: InputDecoration(
                  labelText:
                      context.tr('প্রাথমিক পাসওয়ার্ড', 'Initial password')),
              validator: (v) => (v ?? '').length < 6
                  ? context.tr('কমপক্ষে ৬ অক্ষর', 'At least 6 characters')
                  : null,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<UserRole>(
              value: _role,
              isExpanded: true,
              decoration:
                  InputDecoration(labelText: context.tr('ভূমিকা', 'Role')),
              items: [
                for (final r in UserRole.values)
                  DropdownMenuItem(
                      value: r,
                      child: Text(bn ? r.bn : r.en,
                          overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (r) => setState(() => _role = r ?? _role),
            ),
          ]),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(context.tr('বাতিল', 'Cancel')),
        ),
        FilledButton(
          onPressed: _busy ? null : _create,
          child: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : Text(context.tr('তৈরি করুন', 'Create')),
        ),
      ],
    );
  }
}
