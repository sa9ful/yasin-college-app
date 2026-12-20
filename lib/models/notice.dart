/// Which section of the college a notice is for.
enum NoticeCategory {
  intermediate('ইন্টারমিডিয়েট', 'Intermediate'),
  honours('অনার্স', 'Honours'),
  degree('ডিগ্রি', 'Degree');

  const NoticeCategory(this.bn, this.en);
  final String bn;
  final String en;

  static NoticeCategory fromName(String? name) =>
      NoticeCategory.values.firstWhere((c) => c.name == name,
          orElse: () => NoticeCategory.intermediate);
}

/// What a post is. Ordinary notices and the Student Corner items share the
/// same collection, so the phone syncs them all with the same cheap reads.
enum NoticeKind {
  notice('নোটিশ', 'Notice'),
  classRoutine('ক্লাস রুটিন', 'Class routine'),
  examRoutine('পরীক্ষার রুটিন', 'Exam routine'),
  syllabus('সিলেবাস', 'Syllabus'),
  questions('পুরনো প্রশ্নপত্র', 'Previous questions'),
  calendar('একাডেমিক ক্যালেন্ডার ও ছুটি', 'Academic calendar & holidays'),
  scholarship('বৃত্তি ও উপবৃত্তি', 'Scholarships & stipends'),
  form('ফর্ম ডাউনলোড', 'Forms');

  const NoticeKind(this.bn, this.en);
  final String bn;
  final String en;

  static NoticeKind fromName(String? name) => NoticeKind.values
      .firstWhere((k) => k.name == name, orElse: () => NoticeKind.notice);
}

enum AttachmentType { pdf, image, document, link }

/// Guess the attachment type from a file name.
AttachmentType attachmentTypeFor(String fileName) {
  final ext = fileName.split('.').last.toLowerCase();
  if (['jpg', 'jpeg', 'png', 'webp', 'gif', 'heic'].contains(ext)) {
    return AttachmentType.image;
  }
  if (ext == 'pdf') return AttachmentType.pdf;
  return AttachmentType.document;
}

class NoticeAttachment {
  const NoticeAttachment(
      {required this.name, required this.url, required this.type});

  final String name;
  final String url;
  final AttachmentType type;

  factory NoticeAttachment.fromMap(Map<String, dynamic> map) =>
      NoticeAttachment(
        name: map['name'] as String? ?? '',
        url: map['url'] as String? ?? '',
        type: AttachmentType.values.firstWhere(
          (t) => t.name == map['type'],
          orElse: () => AttachmentType.link,
        ),
      );

  Map<String, dynamic> toMap() => {'name': name, 'url': url, 'type': type.name};
}

/// One notice. Field names match the Firestore document fields.
class Notice {
  const Notice({
    required this.id,
    required this.titleBn,
    required this.titleEn,
    required this.bodyBn,
    required this.bodyEn,
    required this.category,
    required this.publishedAt,
    this.pinned = false,
    this.attachments = const [],
    this.createdBy = '',
    this.createdByName = '',
    this.kind = NoticeKind.notice,
    this.keepForever = false,
  });

  /// Kept even after the 2-year automatic clean-up.
  final bool keepForever;

  final NoticeKind kind;

  final String id;
  final String titleBn;
  final String titleEn;
  final String bodyBn;
  final String bodyEn;
  final NoticeCategory category;
  final DateTime publishedAt;
  final bool pinned;
  final List<NoticeAttachment> attachments;

  /// Uid and display name of the staff member who posted it.
  final String createdBy;
  final String createdByName;

  Notice copyWith({String? id}) => Notice(
        id: id ?? this.id,
        titleBn: titleBn,
        titleEn: titleEn,
        bodyBn: bodyBn,
        bodyEn: bodyEn,
        category: category,
        publishedAt: publishedAt,
        pinned: pinned,
        attachments: attachments,
        createdBy: createdBy,
        createdByName: createdByName,
        kind: kind,
        keepForever: keepForever,
      );

  /// Notices from the last 7 days get a "new" badge.
  bool isNew([DateTime? now]) =>
      (now ?? DateTime.now()).difference(publishedAt).inDays < 7;

  String title(bool bn) => bn ? titleBn : (titleEn.isEmpty ? titleBn : titleEn);
  String body(bool bn) => bn ? bodyBn : (bodyEn.isEmpty ? bodyBn : bodyEn);

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return [titleBn, titleEn, bodyBn, bodyEn]
        .any((s) => s.toLowerCase().contains(q));
  }

  /// [publishedAt] may arrive as DateTime, milliseconds, ISO string,
  /// or a Firestore Timestamp (anything with toDate()).
  factory Notice.fromMap(String id, Map<String, dynamic> map) {
    final raw = map['publishedAt'];
    DateTime date;
    if (raw is DateTime) {
      date = raw;
    } else if (raw is int) {
      date = DateTime.fromMillisecondsSinceEpoch(raw);
    } else if (raw is String) {
      date = DateTime.tryParse(raw) ?? DateTime.now();
    } else {
      try {
        date = (raw as dynamic).toDate() as DateTime;
      } catch (_) {
        date = DateTime.now();
      }
    }
    return Notice(
      id: id,
      titleBn: map['titleBn'] as String? ?? '',
      titleEn: map['titleEn'] as String? ?? '',
      bodyBn: map['bodyBn'] as String? ?? '',
      bodyEn: map['bodyEn'] as String? ?? '',
      category: NoticeCategory.fromName(map['category'] as String?),
      publishedAt: date,
      pinned: map['pinned'] as bool? ?? false,
      attachments: (map['attachments'] as List<dynamic>? ?? [])
          .map((a) =>
              NoticeAttachment.fromMap(Map<String, dynamic>.from(a as Map)))
          .toList(),
      createdBy: map['createdBy'] as String? ?? '',
      createdByName: map['createdByName'] as String? ?? '',
      kind: NoticeKind.fromName(map['kind'] as String?),
      keepForever: map['keepForever'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'titleBn': titleBn,
        'titleEn': titleEn,
        'bodyBn': bodyBn,
        'bodyEn': bodyEn,
        'category': category.name,
        'publishedAt': publishedAt,
        'pinned': pinned,
        'attachments': attachments.map((a) => a.toMap()).toList(),
        'createdBy': createdBy,
        'createdByName': createdByName,
        'kind': kind.name,
        'keepForever': keepForever,
      };
}

/// Pinned first, then newest first.
List<Notice> sortNotices(Iterable<Notice> notices) {
  final list = notices.toList()
    ..sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.publishedAt.compareTo(a.publishedAt);
    });
  return list;
}

/// Notices from year N are removed when year N+2 starts, so anything
/// published before 1 January of last year has expired.
DateTime noticeCutoff([DateTime? now]) =>
    DateTime((now ?? DateTime.now()).year - 1, 1, 1);

bool isExpired(Notice n, [DateTime? now]) =>
    !n.keepForever && n.publishedAt.isBefore(noticeCutoff(now));
