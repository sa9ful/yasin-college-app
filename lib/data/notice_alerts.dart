import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../firebase_options.dart';
import '../models/notice.dart';

/// New-notice notifications without a server (free Spark plan).
///
/// About once an hour, from 7 am to 10 pm, the phone reads ONE small
/// document (`config/meta`) in the background. When it names a notice the
/// phone has not seen, a notification with the app's own chime is shown.
/// Opening the app also marks the latest notice as seen, so nobody is told
/// about something they already saw.
class NoticeAlerts {
  NoticeAlerts._();

  static const _task = 'notice-check';
  static const _channelId = 'notices_v1';
  static const _kSeen = 'alert_seen_id';
  static const kEnabled = 'alerts_enabled';
  static const kCategories = 'alerts_categories';

  static final _plugin = FlutterLocalNotificationsPlugin();

  /// Notice id from a tapped notification, opened once the app is ready.
  static final pendingNoticeId = ValueNotifier<String?>(null);

  static AndroidNotificationChannel get _channel =>
      const AndroidNotificationChannel(
        _channelId,
        'নতুন নোটিশ',
        description: 'কলেজের নতুন নোটিশ প্রকাশ হলে জানাবে',
        importance: Importance.high,
        sound: RawResourceAndroidNotificationSound('notice_chime'),
        playSound: true,
      );

  static Future<void> _initPlugin() async {
    await _plugin.initialize(
      const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_notice')),
      onDidReceiveNotificationResponse: (r) =>
          pendingNoticeId.value = r.payload,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);
  }

  /// Called once at app start (Android only).
  static Future<void> start() async {
    if (!Platform.isAndroid) return;
    try {
      await _initPlugin();
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true) {
        pendingNoticeId.value = launch!.notificationResponse?.payload;
      }
      await Workmanager().initialize(alertsCallbackDispatcher);
      await Workmanager().registerPeriodicTask(
        _task,
        _task,
        frequency: const Duration(hours: 1),
        existingWorkPolicy: ExistingWorkPolicy.keep,
        constraints: Constraints(networkType: NetworkType.connected),
      );
    } catch (e) {
      debugPrint('Notice alerts unavailable: $e');
    }
  }

  /// Asks for the Android 13+ notification permission (once).
  static Future<void> askPermission() async {
    if (!Platform.isAndroid) return;
    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    } catch (_) {}
  }

  /// The app synced: whatever `config/meta` names now has been seen.
  static Future<void> markSeen(Map<String, dynamic>? meta) async {
    final id = meta?['lastId'] as String?;
    if (id == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSeen, id);
  }

  static Future<Set<NoticeCategory>> categories() async {
    final prefs = await SharedPreferences.getInstance();
    final names = prefs.getStringList(kCategories);
    if (names == null) return NoticeCategory.values.toSet();
    return names.map(NoticeCategory.fromName).toSet();
  }

  static Future<bool> enabled() async =>
      (await SharedPreferences.getInstance()).getBool(kEnabled) ?? true;

  static Future<void> setPrefs(
      {required bool on, required Set<NoticeCategory> cats}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kEnabled, on);
    await prefs.setStringList(kCategories, cats.map((c) => c.name).toList());
  }

  /// Background check: one document read, nothing if it's night.
  static Future<void> backgroundCheck() async {
    final hour = DateTime.now().hour;
    if (hour < 7 || hour >= 22) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    if (prefs.getBool(kEnabled) == false) return;

    final opts = DefaultFirebaseOptions.currentPlatform;
    if (opts == null) return;
    final url = Uri.parse(
        'https://firestore.googleapis.com/v1/projects/${opts.projectId}/databases/(default)/documents/config/meta'
        '?key=${opts.apiKey}&mask.fieldPaths=lastId&mask.fieldPaths=lastTitleBn'
        '&mask.fieldPaths=lastTitleEn&mask.fieldPaths=lastCategory');
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);
    Map<String, dynamic> fields;
    try {
      final res = await (await client.getUrl(url)).close();
      if (res.statusCode != 200) return;
      final body = jsonDecode(await res.transform(utf8.decoder).join());
      fields = Map<String, dynamic>.from(body['fields'] ?? const {});
    } finally {
      client.close();
    }
    String? str(String k) => (fields[k] as Map?)?['stringValue'] as String?;
    final id = str('lastId');
    if (id == null) return;
    final seen = prefs.getString(_kSeen);
    await prefs.setString(_kSeen, id);
    if (seen == null || seen == id) return; // first run, or nothing new

    final cat = NoticeCategory.fromName(str('lastCategory'));
    final cats = prefs.getStringList(kCategories);
    if (cats != null && !cats.contains(cat.name)) return;

    final bn = prefs.getString('app_lang') != 'en';
    final titleBn = str('lastTitleBn') ?? '';
    final titleEn = str('lastTitleEn') ?? '';
    final title = bn || titleEn.isEmpty ? titleBn : titleEn;

    await _initPlugin();
    await _plugin.show(
      id.hashCode & 0x7fffffff,
      bn ? 'নতুন নোটিশ · ${cat.bn}' : 'New notice · ${cat.en}',
      title,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
          sound: const RawResourceAndroidNotificationSound('notice_chime'),
          largeIcon: const DrawableResourceAndroidBitmap('notice_logo'),
          color: const Color(0xFF2F6BC4),
          styleInformation: BigTextStyleInformation(title),
        ),
      ),
      payload: id,
    );
  }
}

@pragma('vm:entry-point')
void alertsCallbackDispatcher() {
  Workmanager().executeTask((task, input) async {
    try {
      await NoticeAlerts.backgroundCheck();
    } catch (_) {}
    return true;
  });
}
