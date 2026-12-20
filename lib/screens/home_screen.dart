import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/college_info.dart';
import '../core/language.dart';
import '../core/links.dart';
import '../data/repositories.dart';
import '../models/notice.dart';
import '../widgets/feature_tile.dart';
import '../widgets/language_toggle.dart';
import '../widgets/notice_card.dart';
import '../auth/auth_service.dart';
import 'about_screen.dart';
import 'admin/admin_home_screen.dart';
import 'admin/login_screen.dart';
import 'fees_screen.dart';
import 'update_sheet.dart';
import 'contact_screen.dart';
import 'links_screen.dart';
import 'notice_detail_screen.dart';
import 'notices_screen.dart';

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
  _Feature('ফর্ম ডাউনলোড', 'Form Download', Icons.file_download_rounded,
      const Color(0xFF4F55D8), showComingSoon),
  _Feature('ক্লাস রুটিন', 'Class Routine', Icons.calendar_month_rounded,
      const Color(0xFFD9822B), showComingSoon),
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
      const Color(0xFFD9475B), showComingSoon),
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

  late final Stream<List<Notice>> _notices = noticeRepository.watchNotices();

  @override
  void dispose() {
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
    return Scaffold(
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
            const SizedBox(height: 26),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _features.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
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
            _stagger(0.5, _LatestNotices(stream: _notices)),
            const SizedBox(height: 24),
            Center(
              child: Text(
                context.tr(
                  'EIIN: ${toBnDigits(CollegeInfo.eiin)}  •  কলেজ কোড: ${toBnDigits(CollegeInfo.nuCollegeCode)}',
                  'EIIN: ${CollegeInfo.eiin}  •  College code: ${CollegeInfo.nuCollegeCode}',
                ),
                style: const TextStyle(
                    fontSize: 12.5, color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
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

class _LatestNotices extends StatelessWidget {
  const _LatestNotices({required this.stream});
  final Stream<List<Notice>> stream;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.sky.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.notifications_active_rounded,
                  color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                context.tr('সর্বশেষ নোটিশ', 'Latest Notices'),
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => _push(context, const NoticesScreen()),
                child: Text(context.tr('সব দেখুন', 'See all')),
              ),
            ],
          ),
          const SizedBox(height: 6),
          StreamBuilder<List<Notice>>(
            stream: stream,
            builder: (context, snap) {
              if (!snap.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final latest = snap.data!.take(3).toList();
              return Column(
                children: [
                  for (final n in latest) ...[
                    NoticeCard(
                      notice: n,
                      onTap: () =>
                          _push(context, NoticeDetailScreen(notice: n)),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              );
            },
          ),
        ],
      ),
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
