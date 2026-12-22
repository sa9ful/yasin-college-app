// Firebase project "Yasin College" (yasin-college).
// These are public client identifiers, safe to ship inside the app.
// Access is controlled by the Firestore/Storage security rules.
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  /// Null on platforms that are not registered in Firebase yet.
  static FirebaseOptions? get currentPlatform {
    if (kIsWeb) return null;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => android,
      _ => null,
    };
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDOB8Zr-p5K22sYoZ8G0jVKb1kBzBOnqLY',
    appId: '1:310387733098:android:3c9024a87cc500503c1013',
    messagingSenderId: '310387733098',
    projectId: 'yasin-college',
    storageBucket: 'yasin-college.firebasestorage.app',
  );
}
