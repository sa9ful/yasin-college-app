import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One fee type in the "আবেদন ফি" list.
class FeeItem {
  const FeeItem(this.bn, this.en, this.amount);
  final String bn;
  final String en;
  final int amount;

  factory FeeItem.fromMap(Map<String, dynamic> m) => FeeItem(
        (m['bn'] as String?) ?? '',
        (m['en'] as String?) ?? '',
        (m['amount'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toMap() => {'bn': bn, 'en': en, 'amount': amount};
}

/// Fee list and the college's mobile-banking numbers: one document,
/// `config/payment`, so opening the page costs one read.
class PaymentConfig {
  const PaymentConfig({
    required this.items,
    this.bkash = '',
    this.nagad = '',
    this.rocket = '',
    this.noteBn = '',
    this.admissionFees = const [0, 0, 0, 0],
  });

  final List<FeeItem> items;
  final String bkash;
  final String nagad;
  final String rocket;
  final String noteBn;

  /// Admission fee by level: HSC, Degree, Honours, Masters.
  final List<int> admissionFees;

  bool get hasNumber =>
      bkash.isNotEmpty || nagad.isNotEmpty || rocket.isNotEmpty;

  /// Shown until the accountant saves the real list.
  static const defaults = PaymentConfig(items: [
    FeeItem(
        'প্রাথমিক আবেদন ফি (অনার্স)', 'Initial application fee (Honours)', 0),
    FeeItem(
        'প্রাথমিক আবেদন ফি (ডিগ্রী)', 'Initial application fee (Degree)', 0),
    FeeItem('প্রাথমিক আবেদন ফি (প্রিলিমিনারি টু মাস্টার্স)',
        'Initial application fee (Preliminary to Masters)', 0),
    FeeItem('প্রাথমিক আবেদন ফি (মাস্টার্স শেষ পর্ব)',
        'Initial application fee (Masters final)', 0),
    FeeItem('ভর্তি বাতিল ফি', 'Admission cancellation fee', 0),
    FeeItem('ছাড়পত্র ফি', 'Clearance (TC) fee', 0),
    FeeItem('প্রত্যয়ন পত্র ফি', 'Certificate of attestation fee', 0),
    FeeItem('দ্বিনকল প্রবেশপত্র ফি', 'Duplicate admit card fee', 0),
    FeeItem('প্রশংসাপত্র ফি', 'Testimonial fee', 0),
    FeeItem('চারিত্রিক সনদপত্র', 'Character certificate', 0),
    FeeItem('রেজিস্ট্রেশন কার্ড ফি', 'Registration card fee', 0),
    FeeItem('আইডি কার্ড ইস্যু ফি', 'ID card issue fee', 0),
    FeeItem('নম্বরপত্র উত্তোলন ফিস', 'Mark sheet collection fee', 0),
    FeeItem('মূলসনদ উত্তোলন ফি', 'Original certificate collection fee', 0),
    FeeItem('সুপারিশ পত্র', 'Recommendation letter', 0),
  ]);

  factory PaymentConfig.fromMap(Map<String, dynamic>? m) {
    if (m == null) return defaults;
    final items = (m['items'] as List?)
            ?.whereType<Map>()
            .map((e) => FeeItem.fromMap(Map<String, dynamic>.from(e)))
            .toList() ??
        const <FeeItem>[];
    return PaymentConfig(
      items: items.isEmpty ? defaults.items : items,
      bkash: (m['bkash'] as String?) ?? '',
      nagad: (m['nagad'] as String?) ?? '',
      rocket: (m['rocket'] as String?) ?? '',
      noteBn: (m['noteBn'] as String?) ?? '',
      admissionFees: [
        for (var i = 0; i < 4; i++)
          ((m['admissionFees'] as List?)?.elementAtOrNull(i) as num?)
                  ?.toInt() ??
              0
      ],
    );
  }

  Map<String, dynamic> toMap() => {
        'items': items.map((e) => e.toMap()).toList(),
        'bkash': bkash.trim(),
        'nagad': nagad.trim(),
        'rocket': rocket.trim(),
        'noteBn': noteBn.trim(),
        'admissionFees': admissionFees,
        'updatedAt': FieldValue.serverTimestamp(),
      };
}

/// One payment a student reported (mobile banking + TrxID).
class FeePayment {
  FeePayment(this.id, this.m);
  final String id;
  final Map<String, dynamic> m;

  String s(String k) => (m[k] as String?) ?? '';
  int get amount => (m['amount'] as num?)?.toInt() ?? 0;

  /// pending | verified | rejected
  String get status => s('status').isEmpty ? 'pending' : s('status');
  DateTime? get createdAt => (m['createdAt'] as Timestamp?)?.toDate();

  /// Short code the student can show at the office.
  String get ref => id.substring(0, 8).toUpperCase();
}

class PaymentService {
  PaymentService._();

  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static DocumentReference<Map<String, dynamic>> get _cfg =>
      _db.doc('config/payment');
  static CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('payments');
  static const _kMine = 'my_payments';

  static Future<PaymentConfig> config() async {
    try {
      final d = await _cfg.get();
      return PaymentConfig.fromMap(d.data());
    } catch (_) {
      try {
        final d = await _cfg.get(const GetOptions(source: Source.cache));
        return PaymentConfig.fromMap(d.data());
      } catch (_) {
        // Offline and never loaded: show the form with the usual fee list.
        return PaymentConfig.defaults;
      }
    }
  }

  static Future<void> saveConfig(PaymentConfig c) => _cfg.set(c.toMap());

  static Future<FeePayment> submit(Map<String, dynamic> data) async {
    final doc = _col.doc();
    final full = {
      ...data,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    };
    await doc.set(full);
    final prefs = await SharedPreferences.getInstance();
    final mine = prefs.getStringList(_kMine) ?? <String>[];
    await prefs.setStringList(_kMine, [doc.id, ...mine].take(30).toList());
    return FeePayment(doc.id, {...data, 'status': 'pending'});
  }

  /// The student's own payments: one read each, at most 30.
  static Future<List<FeePayment>> mine() async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_kMine) ?? const <String>[];
    final docs = await Future.wait(ids.map((id) => _col.doc(id).get()));
    return [
      for (final d in docs)
        if (d.exists) FeePayment(d.id, d.data()!)
    ];
  }

  // ---- Accountant / Super Admin ----

  static Future<List<FeePayment>> list(String status) async {
    final q = await _col.where('status', isEqualTo: status).limit(300).get();
    final list = q.docs.map((d) => FeePayment(d.id, d.data())).toList()
      ..sort((a, b) => (b.createdAt ?? DateTime(2100))
          .compareTo(a.createdAt ?? DateTime(2100)));
    return list;
  }

  static Future<int> pendingCount() async =>
      (await _col.where('status', isEqualTo: 'pending').count().get()).count ??
      0;

  /// Marks a payment and keeps the student's invoice in step:
  /// `invoices/{type}_{roll}_{mobile}` holds the verified payments.
  static Future<void> setStatus(FeePayment p, String status, String byUid) {
    final batch = _db.batch();
    batch.update(_col.doc(p.id), {
      'status': status,
      'checkedBy': byUid,
      'checkedAt': FieldValue.serverTimestamp(),
    });
    final inv = _db
        .doc('invoices/${invoiceId(p.s('type'), p.s('roll'), p.s('mobile'))}');
    if (status == 'verified') {
      batch.set(
          inv,
          {
            'items': {
              p.id: {
                'feeBn': p.s('feeBn'),
                'feeEn': p.s('feeEn'),
                'amount': p.amount,
                'method': p.s('method'),
                'trxId': p.s('trxId'),
                'sender': p.s('sender'),
                'name': p.s('name'),
                'roll': p.s('roll'),
                'mobile': p.s('mobile'),
                'level': p.s('level'),
                'department': p.s('department'),
                'className': p.s('className'),
                'session': p.s('session'),
                'paidAt': p.m['createdAt'],
                'verifiedAt': FieldValue.serverTimestamp(),
              }
            }
          },
          SetOptions(merge: true));
    } else {
      batch.set(
          inv,
          {
            'items': {p.id: FieldValue.delete()}
          },
          SetOptions(merge: true));
    }
    return batch.commit();
  }

  /// type: application | admission
  static String invoiceId(String type, String roll, String mobile) =>
      '${type.isEmpty ? 'application' : type}_${roll.trim().toUpperCase()}_${mobile.trim()}';

  /// Verified payments for one student, newest first. One read.
  static Future<List<Map<String, dynamic>>> invoice(
      String type, String roll, String mobile) async {
    final d = await _db.doc('invoices/${invoiceId(type, roll, mobile)}').get();
    final items = (d.data()?['items'] as Map?) ?? const {};
    final list = [
      for (final e in items.entries)
        {'id': e.key, ...Map<String, dynamic>.from(e.value as Map)}
    ];
    list.sort((a, b) => ((b['paidAt'] as Timestamp?)?.millisecondsSinceEpoch ??
            0)
        .compareTo((a['paidAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0));
    return list;
  }

  static Future<void> delete(String id) => _col.doc(id).delete();
}
