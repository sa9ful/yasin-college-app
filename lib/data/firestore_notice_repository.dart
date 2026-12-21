import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/notice.dart';
import 'notice_repository.dart';
import 'storage_service.dart';
import 'notice_alerts.dart';

/// Notices in the Firestore collection `notices`, tuned for very few reads.
///
/// * Notices are kept in Firestore's offline cache on the phone.
/// * Opening the app reads ONE small document, `config/meta`, whose
///   `noticesVersion` changes whenever any notice is saved or removed.
/// * Only if it changed are the notices with a newer `updatedAt` fetched,
///   so an unchanged board costs 1 read and a new notice costs 2.
/// * Deleting marks the notice `deleted: true` so other phones learn about
///   it through the same "changed since" query.
class FirestoreNoticeRepository extends NoticeRepository {
  FirestoreNoticeRepository([FirebaseFirestore? db])
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('notices');
  DocumentReference<Map<String, dynamic>> get _meta => _db.doc('config/meta');

  static const _kVersion = 'notices_version';
  static const _kSince = 'notices_synced_until';
  static const _kCleaned = 'notices_cleaned_on';
  static const _minGap = Duration(minutes: 2);

  final _controller = StreamController<List<Notice>>.broadcast();
  List<Notice>? _last;
  Future<void>? _running;
  DateTime _lastCheck = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  bool get canWrite => true;

  @override
  String newId() => _col.doc().id;

  @override
  Stream<List<Notice>> watchNotices() async* {
    if (_last != null) yield _last!;
    unawaited(refresh());
    yield* _controller.stream;
  }

  @override
  Future<void> refresh({bool force = false}) {
    if (_running != null) return _running!;
    if (!force &&
        _last != null &&
        DateTime.now().difference(_lastCheck) < _minGap) {
      return Future.value();
    }
    return _running = _sync().whenComplete(() => _running = null);
  }

  void _emit(Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    _last = sortNotices(docs
        .where((d) => d.data()['deleted'] != true)
        .map((d) => Notice.fromMap(d.id, d.data()))
        .where((n) => !isExpired(n)));
    _controller.add(_last!);
  }

  Future<void> _sync() async {
    _lastCheck = DateTime.now();
    var cachedCount = 0;
    try {
      final cached = await _col.get(const GetOptions(source: Source.cache));
      cachedCount = cached.size;
      if (_last == null || cached.size > 0) _emit(cached.docs);
    } catch (_) {
      if (_last == null) _controller.add(_last = const []);
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final meta =
          await _meta.get(const GetOptions(source: Source.server)); // 1 read
      final version = (meta.data()?['noticesVersion'] as Timestamp?)
          ?.millisecondsSinceEpoch;
      if (version == null) {
        if (_last == null) _controller.add(_last = const []);
        return;
      }
      // Anything the app has synced needs no background notification.
      await NoticeAlerts.markSeen(meta.data());
      if (version == prefs.getInt(_kVersion) && cachedCount > 0) return;

      final since = prefs.getInt(_kSince) ?? 0;
      final query = since == 0 || cachedCount == 0
          ? _col
          : _col.where('updatedAt',
              isGreaterThan: Timestamp.fromMillisecondsSinceEpoch(since));
      final changed = await query.get(const GetOptions(source: Source.server));

      var newest = since;
      for (final d in changed.docs) {
        final t =
            (d.data()['updatedAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
        if (t > newest) newest = t;
      }
      await prefs.setInt(_kSince, newest);
      await prefs.setInt(_kVersion, version);

      final all = await _col.get(const GetOptions(source: Source.cache));
      _emit(all.docs);
    } catch (_) {
      // Offline: the cached notices stay on screen.
    }
  }

  WriteBatch _bump(WriteBatch b, [Notice? latest]) => b
    ..set(
        _meta,
        {
          'noticesVersion': FieldValue.serverTimestamp(),
          // Read by phones in the background to show a notification.
          if (latest != null) ...{
            'lastId': latest.id,
            'lastTitleBn': latest.titleBn,
            'lastTitleEn': latest.titleEn,
            'lastCategory': latest.category.name,
            'lastKind': latest.kind.name,
            'lastAt': FieldValue.serverTimestamp(),
          },
        },
        SetOptions(merge: true));

  @override
  Future<void> save(Notice notice, {bool isNew = false}) async {
    final batch = _db.batch()
      ..set(_col.doc(notice.id), {
        ...notice.toMap(),
        'deleted': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    await _bump(batch, isNew ? notice : null).commit();
    await refresh(force: true);
  }

  @override
  Future<void> delete(String id) => deleteMany([id]);

  /// Removes notices and their files. Each notice is left as a tiny
  /// "deleted" marker so other phones drop it at their next sync.
  /// Expired notices are removed outright (phones hide them anyway).
  Future<void> deleteMany(List<String> ids, {bool hard = false}) async {
    for (var start = 0; start < ids.length; start += 200) {
      final part = ids.skip(start).take(200).toList();
      final snaps = await Future.wait(part.map((id) => _col
          .doc(id)
          .get(const GetOptions(source: Source.cache))
          .catchError((_) => _col.doc(id).get())));
      for (final s in snaps) {
        final atts = (s.data()?['attachments'] as List? ?? [])
            .map((a) =>
                NoticeAttachment.fromMap(Map<String, dynamic>.from(a as Map)))
            .toList();
        await StorageService.deleteFiles(atts);
      }
      final batch = _db.batch();
      for (final id in part) {
        if (hard) {
          batch.delete(_col.doc(id));
        } else {
          batch.update(_col.doc(id), {
            'deleted': true,
            'attachments': [],
            'bodyBn': '',
            'bodyEn': '',
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }
      await _bump(batch).commit();
    }
    await refresh(force: true);
  }

  /// Super Admin housekeeping, at most once a day: removes notices from
  /// before 1 January of last year (unless "keep permanently"), with their
  /// files. Costs one read per expired notice, nothing when there are none.
  Future<int> autoCleanIfDue() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now();
    final key = '${today.year}-${today.month}-${today.day}';
    if (prefs.getString(_kCleaned) == key) return 0;
    final old = await _col
        .where('publishedAt',
            isLessThan: Timestamp.fromDate(noticeCutoff(today)))
        .get(const GetOptions(source: Source.server));
    final ids = old.docs
        .where((d) => d.data()['keepForever'] != true)
        .map((d) => d.id)
        .toList();
    if (ids.isNotEmpty) await deleteMany(ids, hard: true);
    await prefs.setString(_kCleaned, key);
    return ids.length;
  }
}
