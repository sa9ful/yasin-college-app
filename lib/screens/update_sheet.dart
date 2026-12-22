import 'dart:async';

import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:url_launcher/url_launcher.dart';

import '../auth/auth_service.dart';
import '../core/app_colors.dart';
import '../core/language.dart';
import '../core/store.dart';
import '../data/storage_service.dart';
import '../data/update_service.dart';

/// Bottom sheet that checks for a new version, downloads it with a
/// spinning progress wheel and opens the installer.
Future<void> showUpdateSheet(BuildContext context) =>
    kPlayStore ? _playUpdate(context) : _sideloadSheet(context);

/// Play build: Google Play downloads and installs the update itself
/// (Play's own screen with progress). Play does not allow apps to
/// install APKs on their own.
Future<void> _playUpdate(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final upToDate =
      context.tr('আপনার অ্যাপ সর্বশেষ সংস্করণে আছে', 'Your app is up to date');
  messenger.showSnackBar(SnackBar(
      duration: const Duration(seconds: 1),
      content: Text(
          context.tr('নতুন সংস্করণ খোঁজা হচ্ছে…', 'Checking for updates…'))));
  try {
    final info = await InAppUpdate.checkForUpdate();
    if (info.updateAvailability == UpdateAvailability.updateAvailable) {
      await InAppUpdate.performImmediateUpdate();
    } else {
      messenger.showSnackBar(SnackBar(content: Text(upToDate)));
    }
  } catch (_) {
    // Not installed from Play (or Play unavailable): open the store page.
    await launchUrl(Uri.parse(kPlayStoreUrl),
        mode: LaunchMode.externalApplication);
  }
}

Future<void> _sideloadSheet(BuildContext context) => showModalBottomSheet(
      context: context,
      isDismissible: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _UpdateSheet(),
    );

enum _Stage { checking, upToDate, available, downloading, installing, error }

class _UpdateSheet extends StatefulWidget {
  const _UpdateSheet();

  @override
  State<_UpdateSheet> createState() => _UpdateSheetState();
}

class _UpdateSheetState extends State<_UpdateSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200))
    ..repeat();
  _Stage _stage = _Stage.checking;
  AppRelease? _release;
  double _progress = 0;
  String _error = '';
  String _installed = '';

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    setState(() => _stage = _Stage.checking);
    try {
      if (!AuthService.firebaseReady) throw StateError('offline');
      final v = await UpdateService.installedVersion();
      _installed = v.name;
      final r = await UpdateService.checkForUpdate();
      if (!mounted) return;
      setState(() {
        _release = r;
        _stage = r == null ? _Stage.upToDate : _Stage.available;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _stage = _Stage.error;
        _error = '$e';
      });
    }
  }

  Future<void> _download() async {
    final r = _release!;
    setState(() {
      _stage = _Stage.downloading;
      _progress = 0;
    });
    try {
      final name = 'yasin-college-${r.versionCode}.apk';
      void progress(double v) => mounted ? setState(() => _progress = v) : null;
      final apk = StorageService.isFirestoreFile(r.apkUrl)
          ? await StorageService.downloadFirestoreFile(r.apkUrl,
              fileName: name, onProgress: progress)
          : await StorageService.downloadUrl(r.apkUrl, name,
              onProgress: progress);
      if (!mounted) return;
      setState(() {
        _stage = _Stage.installing;
        _progress = 1;
      });
      // Hands the APK to Android's installer.
      final ok = await StorageService.openLocal(apk);
      if (!ok && mounted) {
        setState(() {
          _stage = _Stage.error;
          _error = 'PERMISSION';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _stage = _Stage.error;
          _error = '$e';
        });
      }
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  Widget _wheel({double? value, IconData icon = Icons.sync_rounded}) =>
      SizedBox(
        width: 120,
        height: 120,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: value,
                strokeWidth: 8,
                strokeCap: StrokeCap.round,
                backgroundColor: AppColors.sky,
                color: AppColors.primary,
              ),
            ),
            RotationTransition(
              turns: _spin,
              child: Icon(icon, size: 40, color: AppColors.primaryLight),
            ),
            if (value != null && value > 0)
              Positioned(
                bottom: 26,
                child: Text(
                  formatNumber((value * 100).round(), context.lang) +
                      context.tr('%', '%'),
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark),
                ),
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final bn = context.isBn;
    final r = _release;
    final (Widget visual, String title, String sub, Widget? action) =
        switch (_stage) {
      _Stage.checking => (
          _wheel(),
          context.tr('নতুন সংস্করণ খোঁজা হচ্ছে…', 'Checking for updates…'),
          '',
          null,
        ),
      _Stage.upToDate => (
          const Icon(Icons.verified_rounded,
              size: 96, color: AppColors.logoGreen),
          context.tr('আপনার অ্যাপ সর্বশেষ সংস্করণে আছে',
              'You have the latest version'),
          _installed.isEmpty
              ? ''
              : context.tr('সংস্করণ $_installed', 'Version $_installed'),
          null,
        ),
      _Stage.available => (
          const Icon(Icons.system_update_rounded,
              size: 96, color: AppColors.primary),
          context.tr('নতুন সংস্করণ এসেছে: ${r!.versionName}',
              'New version available: ${r.versionName}'),
          bn ? r.notesBn : (r.notesEn.isEmpty ? r.notesBn : r.notesEn),
          FilledButton.icon(
            onPressed: _download,
            icon: const Icon(Icons.download_rounded),
            label: Text(context.tr('এখনই আপডেট করুন', 'Update now')),
          ),
        ),
      _Stage.downloading => (
          _wheel(value: _progress == 0 ? null : _progress),
          context.tr('আপডেট ডাউনলোড হচ্ছে…', 'Downloading update…'),
          context.tr('অ্যাপ বন্ধ করবেন না', 'Please keep the app open'),
          null,
        ),
      _Stage.installing => (
          _wheel(value: 1, icon: Icons.install_mobile_rounded),
          context.tr('ইনস্টল করা হচ্ছে', 'Installing'),
          context.tr('স্ক্রিনে "Install / আপডেট" চাপুন',
              'Tap "Install" on the screen'),
          null,
        ),
      _Stage.error => (
          const Icon(Icons.error_outline_rounded,
              size: 96, color: AppColors.newBadge),
          context.tr('আপডেট করা যায়নি', 'Could not update'),
          _error.contains('PERMISSION')
              ? context.tr(
                  'সেটিংসে "অজানা অ্যাপ ইনস্টল" অনুমতি দিন, তারপর আবার চেষ্টা করুন',
                  'Allow "Install unknown apps" in settings, then try again')
              : context.tr('ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন',
                  'Check your internet and try again'),
          OutlinedButton.icon(
            onPressed: _check,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(context.tr('আবার চেষ্টা করুন', 'Try again')),
          ),
        ),
    };

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            AnimatedSwitcher(
                duration: const Duration(milliseconds: 300), child: visual),
            const SizedBox(height: 20),
            Text(title,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
            if (sub.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(sub,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 15)),
            ],
            if (action != null) ...[
              const SizedBox(height: 20),
              SizedBox(width: double.infinity, child: action),
            ],
          ],
        ),
      ),
    );
  }
}
