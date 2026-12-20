import 'package:flutter/material.dart';

import '../../auth/auth_service.dart';
import '../../core/app_colors.dart';
import '../../core/language.dart';
import '../../data/repositories.dart';
import '../../models/app_user.dart';
import '../../models/notice.dart';
import '../../widgets/notice_card.dart';
import '../fees_screen.dart';
import 'notice_editor_screen.dart';
import 'publish_update_screen.dart';
import 'staff_screen.dart';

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
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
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
