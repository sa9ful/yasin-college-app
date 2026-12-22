import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Counts phones that installed the app, at one write per phone, ever.
/// The Super Admin reads the totals in the staff panel.
class StatsService {
  StatsService._();

  static const _kCounted = 'install_counted';
  static DocumentReference<Map<String, dynamic>> get _doc =>
      FirebaseFirestore.instance.doc('stats/app');

  static Future<void> countInstallOnce() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_kCounted) == true) return;
      await _doc
          .set({'installs': FieldValue.increment(1)}, SetOptions(merge: true));
      await prefs.setBool(_kCounted, true);
    } catch (_) {
      // Offline: try again next time the app opens.
    }
  }

  static const _kUsers = 'users_count';
  static const _kUsersAt = 'users_count_at';

  /// Number of phones using the app, for the dashboard. Reads the server at
  /// most once every 6 hours; otherwise the saved number is shown.
  static Future<int?> users({bool cachedOnly = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt(_kUsers);
    final at = prefs.getInt(_kUsersAt) ?? 0;
    final fresh = DateTime.now().millisecondsSinceEpoch - at <
        const Duration(hours: 6).inMilliseconds;
    if (cachedOnly || (fresh && saved != null)) return saved;
    try {
      final s = await _doc.get(const GetOptions(source: Source.server));
      final n = (s.data()?['installs'] as num?)?.toInt();
      if (n != null) {
        await prefs.setInt(_kUsers, n);
        await prefs.setInt(_kUsersAt, DateTime.now().millisecondsSinceEpoch);
      }
      return n ?? saved;
    } catch (_) {
      return saved;
    }
  }

  /// Installs, staff accounts, and staff accounts that are active.
  /// Costs about 4 reads.
  static Future<({int installs, int staff, int activeStaff})> load() async {
    final db = FirebaseFirestore.instance;
    final results = await Future.wait([
      _doc.get(const GetOptions(source: Source.server)),
      db.collection('users').count().get(),
      db.collection('users').where('active', isEqualTo: true).count().get(),
      // The release robot is not a person: leave it out of the counts.
      db
          .collection('users')
          .where('role', isEqualTo: 'publisher')
          .count()
          .get(),
    ]);
    final robots = (results[3] as AggregateQuerySnapshot).count ?? 0;
    final s = results[0] as DocumentSnapshot<Map<String, dynamic>>;
    return (
      installs: (s.data()?['installs'] as num?)?.toInt() ?? 0,
      staff: ((results[1] as AggregateQuerySnapshot).count ?? 0) - robots,
      activeStaff: ((results[2] as AggregateQuerySnapshot).count ?? 0) - robots,
    );
  }
}
