import 'package:flutter_test/flutter_test.dart';
import 'package:yasin_college/data/sample_notice_repository.dart';
import 'package:yasin_college/models/notice.dart';

void main() {
  final now = DateTime(2026, 12, 20);

  test('pinned notices come first, then newest', () async {
    final notices = await SampleNoticeRepository(now: now).watchNotices().first;
    final firstUnpinned = notices.indexWhere((n) => !n.pinned);
    expect(notices.take(firstUnpinned).every((n) => n.pinned), isTrue);
    final rest = notices.skip(firstUnpinned).toList();
    for (var i = 1; i < rest.length; i++) {
      expect(rest[i - 1].publishedAt.isAfter(rest[i].publishedAt), isTrue);
    }
  });

  test('every category has sample notices', () async {
    final notices = await SampleNoticeRepository(now: now).watchNotices().first;
    for (final c in NoticeCategory.values) {
      expect(notices.any((n) => n.category == c), isTrue, reason: c.name);
    }
  });

  test('new badge only for the last 7 days', () {
    Notice at(DateTime d) => Notice(
          id: 'x',
          titleBn: 'ক',
          titleEn: 'a',
          bodyBn: '',
          bodyEn: '',
          category: NoticeCategory.degree,
          publishedAt: d,
        );
    expect(at(now.subtract(const Duration(days: 2))).isNew(now), isTrue);
    expect(at(now.subtract(const Duration(days: 8))).isNew(now), isFalse);
  });

  test('search matches Bangla and English text', () {
    final n = Notice(
      id: 'x',
      titleBn: 'ভর্তি বিজ্ঞপ্তি',
      titleEn: 'Admission notice',
      bodyBn: '',
      bodyEn: '',
      category: NoticeCategory.honours,
      publishedAt: now,
    );
    expect(n.matches('ভর্তি'), isTrue);
    expect(n.matches('admission'), isTrue);
    expect(n.matches('result'), isFalse);
  });

  test('toMap/fromMap round trip (Firestore shape)', () {
    final n = Notice(
      id: 'abc',
      titleBn: 'শিরোনাম',
      titleEn: 'Title',
      bodyBn: 'বিস্তারিত',
      bodyEn: 'Body',
      category: NoticeCategory.intermediate,
      publishedAt: now,
      pinned: true,
      attachments: const [
        NoticeAttachment(
            name: 'r.pdf', url: 'https://x/r.pdf', type: AttachmentType.pdf),
      ],
    );
    final back = Notice.fromMap('abc', n.toMap());
    expect(back.titleBn, n.titleBn);
    expect(back.category, NoticeCategory.intermediate);
    expect(back.pinned, isTrue);
    expect(back.publishedAt, now);
    expect(back.attachments.single.type, AttachmentType.pdf);
  });
}
