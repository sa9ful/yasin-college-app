import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One suggestion from a student or teacher. Only the Super Admin can list
/// them; the writer keeps the ids on their own phone to see the result.
class Suggestion {
  Suggestion({
    required this.id,
    required this.text,
    required this.name,
    required this.who,
    required this.status,
    required this.mark,
    this.createdAt,
  });

  final String id;
  final String text;
  final String name;

  /// student | teacher | other
  final String who;

  /// pending | approved
  final String status;

  /// '' | done | consider
  final String mark;
  final DateTime? createdAt;

  factory Suggestion.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const {};
    return Suggestion(
      id: d.id,
      text: (m['text'] as String?) ?? '',
      name: (m['name'] as String?) ?? '',
      who: (m['who'] as String?) ?? 'other',
      status: (m['status'] as String?) ?? 'pending',
      mark: (m['mark'] as String?) ?? '',
      createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

class SuggestionService {
  SuggestionService._();

  static const _kMine = 'my_suggestions';
  static const _kLast = 'suggestion_last_sent';
  static const maxLength = 1000;

  static CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseFirestore.instance.collection('suggestions');

  /// Seconds the writer must still wait before sending again (stops floods).
  static Future<int> waitSeconds() async {
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getInt(_kLast) ?? 0;
    final left = 120 - (DateTime.now().millisecondsSinceEpoch - last) ~/ 1000;
    return left > 0 ? left : 0;
  }

  static Future<void> send(
      {required String text, required String name, required String who}) async {
    final doc = _col.doc();
    await doc.set({
      'text': text.trim(),
      'name': name.trim(),
      'who': who,
      'status': 'pending',
      'mark': '',
      'createdAt': FieldValue.serverTimestamp(),
    });
    final prefs = await SharedPreferences.getInstance();
    final mine = prefs.getStringList(_kMine) ?? <String>[];
    await prefs.setStringList(_kMine, [doc.id, ...mine].take(30).toList());
    await prefs.setInt(_kLast, DateTime.now().millisecondsSinceEpoch);
  }

  /// The writer's own suggestions: one read each, at most 30.
  static Future<List<Suggestion>> mine() async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_kMine) ?? const <String>[];
    final docs = await Future.wait(ids.map((id) => _col.doc(id).get()));
    final alive = docs.where((d) => d.exists).toList();
    if (alive.length != ids.length) {
      // Deleted by the Super Admin: forget them.
      await prefs.setStringList(_kMine, alive.map((d) => d.id).toList());
    }
    return alive.map(Suggestion.fromDoc).toList();
  }

  // ---- Super Admin ----

  static Future<List<Suggestion>> all({required bool pending}) async {
    final q = await _col
        .where('status', isEqualTo: pending ? 'pending' : 'approved')
        .limit(200)
        .get();
    final list = q.docs.map(Suggestion.fromDoc).toList()
      ..sort((a, b) => (b.createdAt ?? DateTime(2100))
          .compareTo(a.createdAt ?? DateTime(2100)));
    // Anything rude that slipped in is removed automatically.
    final rude = list.where((s) => ProfanityFilter.isRude(s.text)).toList();
    for (final s in rude) {
      await delete(s.id);
    }
    return list.where((s) => !rude.contains(s)).toList();
  }

  static Future<int> pendingCount() async {
    final c = await _col.where('status', isEqualTo: 'pending').count().get();
    return c.count ?? 0;
  }

  static Future<void> approve(String id) =>
      _col.doc(id).update({'status': 'approved'});

  static Future<void> setMark(String id, String mark) =>
      _col.doc(id).update({'mark': mark, 'status': 'approved'});

  static Future<void> delete(String id) => _col.doc(id).delete();
}

/// Blocks vulgar words before a suggestion is sent.
class ProfanityFilter {
  ProfanityFilter._();

  // Matched as whole words (English / Banglish).
  static const _words = {
    'fuck',
    'fucking',
    'fucker',
    'fuk',
    'fck',
    'shit',
    'bitch',
    'bastard',
    'asshole',
    'dick',
    'pussy',
    'slut',
    'whore',
    'cunt',
    'motherfucker',
    'porn',
    'nude',
    'boobs',
    'magi',
    'maggi',
    'khanki',
    'khanky',
    'chudi',
    'chuda',
    'chod',
    'choda',
    'chudir',
    'baal',
    'bal',
    'bokachoda',
    'boka choda',
    'shala',
    'sala',
    'haramjada',
    'haramzada',
    'harami',
    'kuttarbaccha',
    'kuttar baccha',
    'shuorer',
    'shuar',
    'gandu',
    'gaand',
    'gand',
    'bessa',
    'beshsha',
    'randi',
    'madarchod',
    'bsdk',
    'bhosdike',
    'lund',
    'putki',
    'tor maa',
    'tor mare',
    'jaura',
    'jawra',
  };

  // Matched anywhere in the text (Bangla script).
  static const _bn = [
    'মাগি',
    'মাগী',
    'খানকি',
    'খানকী',
    'চুদ',
    'চোদ',
    'চুদি',
    'বাল ',
    'বোকাচোদা',
    'হারামজাদা',
    'হারামি',
    'হারামী',
    'কুত্তার বাচ্চা',
    'কুত্তারবাচ্চা',
    'শুয়োরের',
    'শুওরের',
    'গান্ডু',
    'বেশ্যা',
    'রান্ডি',
    'মাদারচোদ',
    'ধোন',
    'পুটকি',
    'পোঁদ',
    'জাউরা',
    'শালা ',
    'শালী',
    'লেংটা',
    'পর্ন',
    'হালার পো',
    'তোর মা',
    'তোর মারে',
  ];

  static bool isRude(String text) {
    final t = ' ${text.toLowerCase()} ';
    for (final b in _bn) {
      if (t.contains(b)) return true;
    }
    final plain = t.replaceAll(RegExp(r'[^a-z\u0980-\u09FF]+'), ' ');
    final words = plain.split(' ').where((w) => w.isNotEmpty).toList();
    final joined = ' ${words.join(' ')} ';
    for (final w in _words) {
      if (w.contains(' ') ? joined.contains(' $w ') : words.contains(w)) {
        return true;
      }
    }
    return false;
  }
}
