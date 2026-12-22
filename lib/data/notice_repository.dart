import '../models/notice.dart';

/// Where notices come from. The app only talks to this interface.
abstract class NoticeRepository {
  /// Live list of all notices (pinned first, newest first).
  Stream<List<Notice>> watchNotices();

  /// Checks the server for changes. Cheap: see FirestoreNoticeRepository.
  Future<void> refresh({bool force = false}) async {}

  /// True when notices can be added/edited (a real database is connected).
  bool get canWrite => false;

  /// A fresh id for a new notice (used to name uploaded files).
  String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  /// Creates or replaces the notice with [Notice.id].
  Future<void> save(Notice notice, {bool isNew = false}) =>
      throw UnsupportedError('read-only');

  Future<void> delete(String id) => throw UnsupportedError('read-only');
}
