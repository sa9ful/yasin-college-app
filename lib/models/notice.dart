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

enum AttachmentType { pdf, image, link }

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
  });

  final String id;
  final String titleBn;
  final String titleEn;
  final String bodyBn;
  final String bodyEn;
  final NoticeCategory category;
  final DateTime publishedAt;
  final bool pinned;
  final List<NoticeAttachment> attachments;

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
