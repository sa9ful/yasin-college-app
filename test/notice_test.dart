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

  test('notices from year N expire when year N+2 starts', () {
    Notice n(DateTime d, {bool keep = false}) => Notice(
        id: 'x',
        titleBn: 't',
        titleEn: '',
        bodyBn: '',
        bodyEn: '',
        category: NoticeCategory.degree,
        publishedAt: d,
        keepForever: keep);
    final in2027 = DateTime(2027, 12, 31);
    final in2028 = DateTime(2028, 1, 1);
    expect(isExpired(n(DateTime(2026, 12, 31)), in2027), isFalse);
    expect(isExpired(n(DateTime(2026, 12, 31)), in2028), isTrue);
    expect(isExpired(n(DateTime(2027, 1, 1)), in2028), isFalse);
    expect(isExpired(n(DateTime(2020, 1, 1), keep: true), in2028), isFalse);
    final back = Notice.fromMap('x', n(DateTime(2026), keep: true).toMap());
    expect(back.keepForever, isTrue);
  });
}
