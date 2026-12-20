import 'notice_repository.dart';
import 'sample_notice_repository.dart';

/// The one place that decides where notices come from.
/// When Firestore is connected, change this to `FirestoreNoticeRepository()`.
NoticeRepository noticeRepository = SampleNoticeRepository();
