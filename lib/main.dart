import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'auth/auth_service.dart';
import 'core/language.dart';
import 'data/firestore_notice_repository.dart';
import 'data/repositories.dart';
import 'data/stats_service.dart';
import 'data/notice_alerts.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));

  final options = DefaultFirebaseOptions.currentPlatform;
  if (options != null) {
    try {
      await Firebase.initializeApp(options: options);
      AuthService.firebaseReady = true;
      noticeRepository = FirestoreNoticeRepository();
      AuthService.instance.start();
      StatsService.countInstallOnce();
      NoticeAlerts.start();
    } catch (e) {
      debugPrint('Firebase not available, using sample notices: $e');
    }
  }

  final language = await LanguageController.load();
  runApp(YasinCollegeApp(language: language));
}
