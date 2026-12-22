import 'package:cloud_firestore/cloud_firestore.dart';

/// Online admission forms, stored at `admissions/{roll}_{mobile}`.
/// Anyone who knows both can read their own form; only staff can list.
class Admission {
  Admission(this.id, this.m);
  final String id;
  final Map<String, dynamic> m;

  String s(String k) => (m[k] as String?) ?? '';
  int get level => (m['level'] as num?)?.toInt() ?? 0;

  /// pending | accepted | rejected
  String get status => s('status').isEmpty ? 'pending' : s('status');
  DateTime? get createdAt => (m['createdAt'] as Timestamp?)?.toDate();

  /// Application number printed on the form.
  String get appNo => 'YC-${s('admissionRoll')}';
}

class AdmissionService {
  AdmissionService._();

  static final _col = FirebaseFirestore.instance.collection('admissions');

  static String idFor(String roll, String mobile) =>
      '${roll.trim().toUpperCase()}_${mobile.trim()}';

  static Future<Admission?> find(String roll, String mobile) async {
    final d = await _col.doc(idFor(roll, mobile)).get();
    return d.exists ? Admission(d.id, d.data()!) : null;
  }

  /// New form, or a fix to one that is still waiting for review.
  static Future<Admission> submit(Map<String, dynamic> data) async {
    final id = idFor(data['admissionRoll'] as String, data['mobile'] as String);
    final ref = _col.doc(id);
    final old = await ref.get();
    if (old.exists && (old.data()?['status'] ?? 'pending') != 'pending') {
      throw StateError('locked');
    }
    final full = {
      ...data,
      'status': 'pending',
      if (!old.exists) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (old.exists) {
      await ref.update(full);
    } else {
      await ref.set(full);
    }
    return Admission(id, {...?old.data(), ...data, 'status': 'pending'});
  }

  // ---- Staff ----
  static Future<List<Admission>> list(String status) async {
    final q = await _col.where('status', isEqualTo: status).limit(500).get();
    final list = q.docs.map((d) => Admission(d.id, d.data())).toList()
      ..sort((a, b) => (b.createdAt ?? DateTime(2100))
          .compareTo(a.createdAt ?? DateTime(2100)));
    return list;
  }

  static Future<int> pendingCount() async =>
      (await _col.where('status', isEqualTo: 'pending').count().get()).count ??
      0;

  static Future<void> setStatus(String id, String status) => _col
      .doc(id)
      .update({'status': status, 'updatedAt': FieldValue.serverTimestamp()});
}
