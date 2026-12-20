import 'dart:async';

import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';

import '../auth/auth_service.dart';
import '../core/app_colors.dart';
import '../core/language.dart';
import '../core/store.dart';
import '../data/update_service.dart';
import '../screens/update_sheet.dart';

/// Looks for a new version when the app opens (1 small read) and again
/// every 6 hours while it stays open. If one exists, a pop-up asks to
/// update, and comes back every 3 minutes until the user updates.
class UpdateWatcher extends StatefulWidget {
  const UpdateWatcher({super.key, required this.child});
  final Widget child;

  @override
  State<UpdateWatcher> createState() => _UpdateWatcherState();
}

class _UpdateWatcherState extends State<UpdateWatcher> {
  static const _remind = Duration(minutes: 3);
  static const _recheck = Duration(hours: 6);

  Timer? _firstTimer;
  Timer? _remindTimer;
  Timer? _checkTimer;
  String? _newVersion;
  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();
    // Let the dashboard appear first.
    _firstTimer = Timer(const Duration(seconds: 4), _check);
    _checkTimer = Timer.periodic(_recheck, (_) => _check());
    _remindTimer = Timer.periodic(_remind, (_) => _prompt());
  }

  @override
  void dispose() {
    _firstTimer?.cancel();
    _remindTimer?.cancel();
    _checkTimer?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    if (!mounted) return;
    try {
      if (kPlayStore) {
        final info = await InAppUpdate.checkForUpdate();
        _newVersion =
            info.updateAvailability == UpdateAvailability.updateAvailable
                ? '${info.availableVersionCode ?? ''}'
                : null;
      } else {
        if (!AuthService.firebaseReady) return;
        _newVersion = (await UpdateService.checkForUpdate())?.versionName;
      }
    } catch (_) {
      return; // offline or not from Play: try again later
    }
    _prompt();
  }

  Future<void> _prompt() async {
    if (_newVersion == null || _dialogOpen || !mounted) return;
    _dialogOpen = true;
    final update = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.system_update_rounded,
            color: AppColors.primary, size: 40),
        title: Text(ctx.tr('নতুন আপডেট এসেছে', 'New update available')),
        content: Text(ctx.tr(
            'অ্যাপের নতুন সংস্করণ এসেছে। এখনই আপডেট করুন, আপনার কিছুই মুছবে না।',
            'A new version of the app is ready. Update now; nothing will be lost.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.tr('পরে', 'Later'))),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.download_rounded),
            label: Text(ctx.tr('আপডেট করুন', 'Update')),
          ),
        ],
      ),
    );
    _dialogOpen = false;
    if (update == true && mounted) {
      await showUpdateSheet(context);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
