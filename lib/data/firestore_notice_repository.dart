import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/notice.dart';
import 'notice_repository.dart';

/// Notices stored in the Firestore collection `notices`.
class FirestoreNoticeRepository extends NoticeRepository {
  FirestoreNoticeRepository([FirebaseFirestore? db])
      : _col = (db ?? FirebaseFirestore.instance).collection('notices');

  final CollectionReference<Map<String, dynamic>> _col;

  @override
  bool get canWrite => true;

  @override
  String newId() => _col.doc().id;

  @override
  Stream<List<Notice>> watchNotices() => _col
      .orderBy('publishedAt', descending: true)
      .limit(300)
      .snapshots()
      .map((s) =>
          sortNotices(s.docs.map((d) => Notice.fromMap(d.id, d.data()))));

  @override
  Future<void> save(Notice notice) => _col.doc(notice.id).set({
        ...notice.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> delete(String id) => _col.doc(id).delete();
}
