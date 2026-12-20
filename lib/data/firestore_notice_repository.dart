import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/notice.dart';
import 'notice_repository.dart';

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
        .map((d) => Notice.fromMap(d.id, d.data())));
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

  WriteBatch _bump(WriteBatch b) => b
    ..set(_meta, {'noticesVersion': FieldValue.serverTimestamp()},
        SetOptions(merge: true));

  @override
  Future<void> save(Notice notice) async {
    final batch = _db.batch()
      ..set(_col.doc(notice.id), {
        ...notice.toMap(),
        'deleted': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    await _bump(batch).commit();
    await refresh(force: true);
  }

  @override
  Future<void> delete(String id) async {
    final batch = _db.batch()
      ..update(_col.doc(id),
          {'deleted': true, 'updatedAt': FieldValue.serverTimestamp()});
    await _bump(batch).commit();
    await refresh(force: true);
  }
}
