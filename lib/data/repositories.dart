import 'notice_repository.dart';
import 'sample_notice_repository.dart';

/// Where notices come from. `main.dart` switches this to Firestore
/// once Firebase starts successfully; tests and unsupported platforms
/// keep the sample data.
NoticeRepository noticeRepository = SampleNoticeRepository();
