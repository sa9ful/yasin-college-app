import 'package:flutter/material.dart';

import '../../auth/auth_service.dart';
import '../../core/app_colors.dart';
import '../../core/language.dart';
import '../../data/repositories.dart';
import '../../data/stats_service.dart';
import '../../data/storage_service.dart';
import '../../models/app_user.dart';
import '../../models/notice.dart';
import '../../widgets/notice_card.dart';
import '../fees_screen.dart';
import 'notice_editor_screen.dart';
import 'publish_update_screen.dart';
import 'staff_screen.dart';
import 'storage_screen.dart';
import 'suggestions_admin_screen.dart';
import 'payments_admin_screen.dart';
import 'admissions_admin_screen.dart';
import '../../data/admission_service.dart';
import '../../data/payment_service.dart';
import '../../data/suggestion_service.dart';
import '../../data/firestore_notice_repository.dart';

/// Staff dashboard. What is shown depends on the signed-in role.
class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppUser?>(
      valueListenable: AuthService.instance.currentUser,
      builder: (context, user, _) {
        if (user == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        return _AdminBody(user: user);
      },
    );
  }
}

class _AdminBody extends StatelessWidget {
  const _AdminBody({required this.user});
  final AppUser user;

  void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final bn = context.isBn;
    final role = user.role;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('অ্যাডমিন প্যানেল', 'Admin Panel')),
        actions: [
          IconButton(
            tooltip: context.tr('লগআউট', 'Log out'),
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              await AuthService.instance.signOut();
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(context, NoticeEditorScreen(user: user)),
        icon: const Icon(Icons.add_rounded),
        label: Text(context.tr('নতুন নোটিশ', 'New notice')),
      ),
      body: StreamBuilder<List<Notice>>(
        stream: noticeRepository.watchNotices(),
        builder: (context, snap) {
          final mine =
              (snap.data ?? const <Notice>[]).where(user.canEdit).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: AppColors.headerGradient,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(children: [
                  const CircleAvatar(
                    radius: 26,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person_rounded,
                        color: AppColors.primary, size: 30),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.name,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700)),
                          Text(bn ? role.bn : role.en,
                              style: const TextStyle(color: Colors.white70)),
                        ]),
                  ),
                ]),
              ),
              if (role.canManageUsers) ...[
                const SizedBox(height: 12),
                const _StatsCard(),
              ],
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  if (role.canManageFees)
                    FutureBuilder<int>(
                      future:
                          AdmissionService.pendingCount().catchError((_) => 0),
                      builder: (context, snap) => _ActionChip(
                        icon: Icons.how_to_reg_rounded,
                        label: context.tr('ভর্তি আবেদন', 'Admissions') +
                            ((snap.data ?? 0) > 0
                                ? ' (${formatNumber(snap.data!, context.lang)} ${context.tr('নতুন', 'new')})'
                                : ''),
                        onTap: () =>
                            _open(context, const AdmissionsAdminScreen()),
                      ),
                    ),
                  if (role.canManageFees)
                    FutureBuilder<int>(
                      future:
                          PaymentService.pendingCount().catchError((_) => 0),
                      builder: (context, snap) => _ActionChip(
                        icon: Icons.price_check_rounded,
                        label: context.tr('আবেদন ফি পেমেন্ট', 'Fee payments') +
                            ((snap.data ?? 0) > 0
                                ? ' (${formatNumber(snap.data!, context.lang)} ${context.tr('নতুন', 'new')})'
                                : ''),
                        onTap: () =>
                            _open(context, const PaymentsAdminScreen()),
                      ),
                    ),
                  if (role.canManageFees)
                    _ActionChip(
                      icon: Icons.payments_rounded,
                      label: context.tr('ফি তথ্য', 'Fees'),
                      onTap: () =>
                          _open(context, const FeesScreen(editable: true)),
                    ),
                  if (role.canManageUsers)
                    _ActionChip(
                      icon: Icons.group_rounded,
                      label: context.tr('ব্যবহারকারী', 'Users'),
                      onTap: () => _open(context, const StaffScreen()),
                    ),
                  if (role.canManageUsers)
                    FutureBuilder<int>(
                      future:
                          SuggestionService.pendingCount().catchError((_) => 0),
                      builder: (context, snap) => _ActionChip(
                        icon: Icons.forum_rounded,
                        label: context.tr('পরামর্শ', 'Suggestions') +
                            ((snap.data ?? 0) > 0
                                ? ' (${formatNumber(snap.data!, context.lang)} ${context.tr('নতুন', 'new')})'
                                : ''),
                        onTap: () =>
                            _open(context, const SuggestionsAdminScreen()),
                      ),
                    ),
                  if (role.canManageUsers)
                    _ActionChip(
                      icon: Icons.donut_large_rounded,
                      label: context.tr(
                          'জায়গা ও পুরনো নোটিশ', 'Space & old notices'),
                      onTap: () => _open(context, const StorageScreen()),
                    ),
                  if (role.canManageUsers)
                    _ActionChip(
                      icon: Icons.cloud_rounded,
                      label: context.tr('ফাইল রাখার জায়গা', 'File storage'),
                      onTap: () => _chooseStorage(context),
                    ),
                  if (role.canPublishUpdate)
                    _ActionChip(
                      icon: Icons.system_update_rounded,
                      label: context.tr(
                          'অ্যাপ আপডেট প্রকাশ', 'Publish app update'),
                      onTap: () => _open(context, const PublishUpdateScreen()),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                context.tr('যে নোটিশগুলো আপনি সম্পাদনা করতে পারেন',
                    'Notices you can edit'),
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              Text(
                bn
                    ? 'বিভাগ: ${role.noticeCategories.map((c) => c.bn).join(', ')}'
                    : 'Sections: ${role.noticeCategories.map((c) => c.en).join(', ')}',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 10),
              if (!snap.hasData)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (mine.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                        context.tr('এখনো কোনো নোটিশ নেই', 'No notices yet'),
                        style: const TextStyle(color: AppColors.textSecondary)),
                  ),
                )
              else
                for (final n in mine)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: NoticeCard(
                      notice: n,
                      onTap: () => _open(
                          context, NoticeEditorScreen(user: user, notice: n)),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

Future<void> _chooseStorage(BuildContext context) async {
  final bn = context.isBn;
  final messenger = ScaffoldMessenger.of(context);
  var current = await StorageService.currentBackend();
  if (!context.mounted) return;
  final picked = await showDialog<FileBackend>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => AlertDialog(
        title: Text(
            bn ? 'নতুন ফাইল কোথায় রাখা হবে?' : 'Where should new files go?'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          RadioListTile<FileBackend>(
            value: FileBackend.firestore,
            groupValue: current,
            onChanged: (v) => setLocal(() => current = v!),
            title: Text(bn
                ? 'ডেটাবেস (ফ্রি Spark প্ল্যান)'
                : 'Database (free Spark plan)'),
            subtitle:
                Text(bn ? 'প্রতি ফাইল সর্বোচ্চ ১০ MB' : 'Up to 10 MB per file'),
          ),
          RadioListTile<FileBackend>(
            value: FileBackend.firebase,
            groupValue: current,
            onChanged: (v) => setLocal(() => current = v!),
            title: Text(bn
                ? 'Firebase Storage (Blaze প্ল্যান)'
                : 'Firebase Storage (Blaze plan)'),
            subtitle: Text(bn
                ? 'আগে Firebase-এ Blaze ও Storage চালু করতে হবে'
                : 'Turn on Blaze and Storage in Firebase first'),
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(bn ? 'বাতিল' : 'Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, current),
              child: Text(bn ? 'সংরক্ষণ' : 'Save')),
        ],
      ),
    ),
  );
  if (picked == null) return;
  try {
    await StorageService.setBackend(picked);
    messenger
        .showSnackBar(SnackBar(content: Text(bn ? 'সংরক্ষণ হয়েছে' : 'Saved')));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(authErrorText(e, bn))));
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      );
}

/// Super Admin only: how many phones have the app, and how many staff.
class _StatsCard extends StatefulWidget {
  const _StatsCard();

  @override
  State<_StatsCard> createState() => _StatsCardState();
}

class _StatsCardState extends State<_StatsCard> {
  late Future<({int installs, int staff, int activeStaff})> _f =
      StatsService.load();

  @override
  void initState() {
    super.initState();
    // Super Admin housekeeping: remove expired notices (once a day).
    final repo = noticeRepository;
    if (repo is FirestoreNoticeRepository) {
      repo.autoCleanIfDue().catchError((_) => 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return FutureBuilder<({int installs, int staff, int activeStaff})>(
      future: _f,
      builder: (context, snap) {
        String v(
                int Function(({int installs, int staff, int activeStaff})) f) =>
            snap.hasData ? formatNumber(f(snap.data!), lang) : '…';
        return Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 6, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.insights_rounded, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(context.tr('অ্যাপের ব্যবহার', 'App usage'),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  IconButton(
                    tooltip: context.tr('আবার দেখুন', 'Refresh'),
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: () => setState(() => _f = StatsService.load()),
                  ),
                ]),
                if (snap.hasError)
                  Text(
                      context.tr('সংখ্যা আনা যায়নি', 'Could not load numbers'),
                      style: const TextStyle(color: AppColors.textSecondary))
                else
                  Row(children: [
                    _Stat(
                        v((s) => s.installs),
                        context.tr('মোট ব্যবহারকারী\n(ফোনে ইনস্টল)',
                            'Total users\n(phones)')),
                    _Stat(
                        v((s) => s.staff),
                        context.tr('শিক্ষক-কর্মচারী\n(অ্যাকাউন্ট)',
                            'Staff\naccounts')),
                    _Stat(
                        v((s) => s.activeStaff),
                        context.tr(
                            'সক্রিয়\nশিক্ষক-কর্মচারী', 'Active\nstaff')),
                  ]),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          Text(value,
              style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark)),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  height: 1.25)),
        ]),
      );
}
