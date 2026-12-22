import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Latest app version, kept in Firestore `config/app`.
class AppRelease {
  const AppRelease({
    required this.versionCode,
    required this.versionName,
    required this.apkUrl,
    this.notesBn = '',
    this.notesEn = '',
  });

  final int versionCode;
  final String versionName;
  final String apkUrl;
  final String notesBn;
  final String notesEn;

  static AppRelease? fromMap(Map<String, dynamic>? m) {
    if (m == null || m['apkUrl'] == null) return null;
    return AppRelease(
      versionCode: (m['versionCode'] as num?)?.toInt() ?? 0,
      versionName: m['versionName'] as String? ?? '',
      apkUrl: m['apkUrl'] as String,
      notesBn: m['notesBn'] as String? ?? '',
      notesEn: m['notesEn'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'versionCode': versionCode,
        'versionName': versionName,
        'apkUrl': apkUrl,
        'notesBn': notesBn,
        'notesEn': notesEn,
        'publishedAt': FieldValue.serverTimestamp(),
      };
}

class UpdateService {
  UpdateService._();

  static DocumentReference<Map<String, dynamic>> get _doc =>
      FirebaseFirestore.instance.doc('config/app');

  static Future<({int code, String name})> installedVersion() async {
    final info = await PackageInfo.fromPlatform();
    return (code: int.tryParse(info.buildNumber) ?? 0, name: info.version);
  }

  /// The newer release, or null when the app is up to date.
  static Future<AppRelease?> checkForUpdate() async {
    final release = AppRelease.fromMap((await _doc.get()).data());
    if (release == null) return null;
    final installed = await installedVersion();
    return release.versionCode > installed.code ? release : null;
  }

  static Future<AppRelease?> current() async =>
      AppRelease.fromMap((await _doc.get()).data());

  static Future<void> publish(AppRelease release) => _doc.set(release.toMap());
}
