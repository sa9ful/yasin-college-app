import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_colors.dart';
import '../core/college_info.dart';
import '../core/language.dart';
import '../core/links.dart';
import '../models/notice.dart';
import '../widgets/feature_tile.dart';
import '../widgets/language_toggle.dart';
import '../widgets/credit_badge.dart';
import '../widgets/update_watcher.dart';
import '../data/notice_alerts.dart';
import '../data/repositories.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'notice_detail_screen.dart';
import '../auth/auth_service.dart';
import 'about_screen.dart';
import 'admin/admin_home_screen.dart';
import 'admin/login_screen.dart';
import 'fees_screen.dart';
import 'update_sheet.dart';
import 'contact_screen.dart';
import 'links_screen.dart';
import 'cv/cv_form_screen.dart';
import 'student_corner_screen.dart';
import 'notices_screen.dart';
import 'suggest/suggest_screen.dart';
import '../data/stats_service.dart';

class _Feature {
  const _Feature(this.bn, this.en, this.icon, this.color, this.open);
  final String bn;
  final String en;
  final IconData icon;
  final Color color;
  final void Function(BuildContext) open;
}

void _push(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

final _features = <_Feature>[
  _Feature('কলেজ নোটিশ', 'Notices', Icons.campaign_rounded,
      const Color(0xFFE8613C), (c) => _push(c, const NoticesScreen())),
  _Feature(
      'অনলাইন ভর্তি',
      'Online Admission',
      Icons.person_add_alt_1_rounded,
      AppColors.primary,
      (c) => _push(c, LinksScreen(groups: const [admissionLinks]))),
  _Feature(
      'ফলাফল',
      'Results',
      Icons.emoji_events_rounded,
      const Color(0xFF0F9D8A),
      (c) => _push(c, LinksScreen(groups: const [resultLinks]))),
  _Feature('আবেদন ফি', 'Application Fee', Icons.receipt_long_rounded,
      const Color(0xFF169B47), (c) => _push(c, const FeesScreen())),
  _Feature('ভর্তি ফি', 'Admission Fee', Icons.payments_rounded,
      const Color(0xFF2E8B6E), (c) => _push(c, const FeesScreen())),
  _Feature(
      'ফর্ম ডাউনলোড',
      'Form Download',
      Icons.file_download_rounded,
      const Color(0xFF4F55D8),
      (c) => _push(c, const NoticesScreen(kind: NoticeKind.form))),
  _Feature(
      'ক্লাস রুটিন',
      'Class Routine',
      Icons.calendar_month_rounded,
      const Color(0xFFD9822B),
      (c) => _push(c, const NoticesScreen(kind: NoticeKind.classRoutine))),
  _Feature('গুরুত্বপূর্ণ লিংক', 'Important Links', Icons.public_rounded,
      const Color(0xFF1D7FA8), (c) => _push(c, const LinksScreen())),
  _Feature('কলেজ পরিচিতি', 'About College', Icons.account_balance_rounded,
      const Color(0xFF7A55C9), (c) => _push(c, const AboutScreen())),
  _Feature(
      'বিভাগসমূহ',
      'Departments',
      Icons.menu_book_rounded,
      const Color(0xFFB0862A),
      (c) => _push(c, const AboutScreen(scrollToDepartments: true))),
  _Feature('যোগাযোগ', 'Contact', Icons.phone_in_talk_rounded,
      const Color(0xFF169B47), (c) => _push(c, const ContactScreen())),
  _Feature('শিক্ষার্থী কর্নার', 'Student Corner', Icons.groups_rounded,
      const Color(0xFFD9475B), (c) => _push(c, const StudentCornerScreen())),
  _Feature('ফ্রি সিভি তৈরি', 'Free CV Maker', Icons.badge_rounded,
      const Color(0xFF0B5E7A), (c) => _push(c, const CvFormScreen())),
  _Feature(
      'পরীক্ষার রুটিন',
      'Exam Routine',
      Icons.event_note_rounded,
      const Color(0xFFC2410C),
      (c) => _push(c, const NoticesScreen(kind: NoticeKind.examRoutine))),
  _Feature(
      'সিলেবাস',
      'Syllabus',
      Icons.library_books_rounded,
      const Color(0xFF6D4AB0),
      (c) => _push(c, const NoticesScreen(kind: NoticeKind.syllabus))),
  _Feature(
      'পুরনো প্রশ্ন',
      'Old Questions',
      Icons.quiz_rounded,
      const Color(0xFF0E7C66),
      (c) => _push(c, const NoticesScreen(kind: NoticeKind.questions))),
  _Feature('পরামর্শ দিন', 'Suggestions', Icons.forum_rounded,
      const Color(0xFF8E44AD), (c) => _push(c, const SuggestScreen())),
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  @override
  void initState() {
    super.initState();
    NoticeAlerts.pendingNoticeId.addListener(_openPending);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _openPending();
      _askNotificationsOnce();
    });
  }

  Future<void> _askNotificationsOnce() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('asked_notifications') == true) return;
    await prefs.setBool('asked_notifications', true);
    await NoticeAlerts.askPermission();
  }

  /// A tapped notification opens its notice.
  Future<void> _openPending() async {
    final id = NoticeAlerts.pendingNoticeId.value;
    if (id == null || !mounted) return;
    NoticeAlerts.pendingNoticeId.value = null;
    await noticeRepository.refresh(force: true);
    final list = await noticeRepository.watchNotices().first;
    if (!mounted) return;
    final match = list.where((n) => n.id == id);
    _push(
        context,
        match.isEmpty
            ? const NoticesScreen()
            : NoticeDetailScreen(notice: match.first));
  }

  @override
  void dispose() {
    NoticeAlerts.pendingNoticeId.removeListener(_openPending);
    _enter.dispose();
    super.dispose();
  }

  /// Fades and lifts each piece in, one after another.
  Widget _stagger(double start, Widget child) {
    final anim = CurvedAnimation(
      parent: _enter,
      curve: Interval(start, (start + 0.45).clamp(0, 1),
          curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: anim,
      builder: (_, c) => Opacity(
        opacity: anim.value,
        child: Transform.translate(
            offset: Offset(0, 18 * (1 - anim.value)), child: c),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bn = context.isBn;
    return UpdateWatcher(
        child: PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _confirmExit(context);
            },
            child: Scaffold(
              body: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    Row(
                      children: [
                        _TopIcon(
                          icon: Icons.person_rounded,
                          tooltip: context.tr('স্টাফ লগইন', 'Staff login'),
                          onTap: () => _push(
                            context,
                            AuthService.instance.currentUser.value != null
                                ? const AdminHomeScreen()
                                : const LoginScreen(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _TopIcon(
                          icon: Icons.system_update_rounded,
                          tooltip: context.tr('আপডেট', 'Update'),
                          onTap: () => showUpdateSheet(context),
                        ),
                        const Spacer(),
                        const LanguageToggle(),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _stagger(0, _Header(bn: bn)),
                    const SizedBox(height: 12),
                    _stagger(0.08, const _UsersPill()),
                    const SizedBox(height: 18),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _features.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 4,
                        mainAxisExtent: 118,
                      ),
                      itemBuilder: (context, i) {
                        final f = _features[i];
                        return _stagger(
                          0.1 + i * 0.035,
                          FeatureTile(
                            icon: f.icon,
                            color: f.color,
                            label: bn ? f.bn : f.en,
                            onTap: () => f.open(context),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    _stagger(0.6, const CreditBadge()),
                  ],
                ),
              ),
            )));
  }
}

/// Back button on the dashboard: ask before leaving the app.
Future<void> _confirmExit(BuildContext context) async {
  final leave = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Image.asset('assets/images/logo.png', width: 64, height: 64),
      title: Text(ctx.tr(
          'আপনি কি অ্যাপ থেকে বের হতে চান?', 'Do you want to exit the app?')),
      actionsAlignment: MainAxisAlignment.spaceEvenly,
      actions: [
        OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('না', 'No'))),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr('হ্যাঁ', 'Yes'))),
      ],
    ),
  );
  if (leave == true) await SystemNavigator.pop();
}

class _Header extends StatelessWidget {
  const _Header({required this.bn});
  final bool bn;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Hero(
          tag: 'college-logo',
          child: Image.asset('assets/images/logo.png', width: 150, height: 150),
        ),
        const SizedBox(height: 14),
        Text(
          bn ? 'স্বাগতম' : 'Welcome',
          style: const TextStyle(fontSize: 15, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 4),
        Text(
          bn ? CollegeInfo.nameBn : CollegeInfo.nameEn,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryDark,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          bn ? 'স্থাপিত ১৯৬৮' : 'Established 1968',
          style: const TextStyle(fontSize: 14, color: AppColors.primary),
        ),
      ],
    );
  }
}

class _TopIcon extends StatelessWidget {
  const _TopIcon(
      {required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Material(
          color: AppColors.sky,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(9),
              child: Icon(icon, color: AppColors.primary, size: 22),
            ),
          ),
        ),
      );
}

/// "Total users: N" under the college name. Shows the saved number at once
/// and refreshes it from the server at most every 6 hours.
class _UsersPill extends StatefulWidget {
  const _UsersPill();

  @override
  State<_UsersPill> createState() => _UsersPillState();
}

class _UsersPillState extends State<_UsersPill> {
  int? _n;

  @override
  void initState() {
    super.initState();
    StatsService.users(cachedOnly: true).then((v) {
      if (mounted && v != null) setState(() => _n = v);
      return StatsService.users();
    }).then((v) {
      if (mounted && v != null) setState(() => _n = v);
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final n = _n;
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.sky,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.people_alt_rounded,
              size: 18, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(
            n == null
                ? context.tr('মোট ব্যবহারকারী: …', 'Total users: …')
                : context.tr(
                    'মোট ব্যবহারকারী: ${formatNumber(n, context.lang)} জন',
                    'Total users: ${formatNumber(n, context.lang)}'),
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryDark),
          ),
        ]),
      ),
    );
  }
}
