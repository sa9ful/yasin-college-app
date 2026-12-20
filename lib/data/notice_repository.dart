import '../models/notice.dart';

/// Where notices come from. The app only talks to this interface,
/// so switching from sample data to Firebase Firestore means writing
/// one new class and changing one line in `repositories.dart`.
abstract class NoticeRepository {
  /// Live list of all notices (pinned first, newest first).
  Stream<List<Notice>> watchNotices();
}
