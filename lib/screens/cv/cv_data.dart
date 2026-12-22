import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Splits a box with one item per line into a clean list.
List<String> linesOf(String s) =>
    s.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();

class CvExperience {
  CvExperience(
      {this.title = '', this.org = '', this.period = '', this.points = ''});
  String title, org, period, points;

  bool get isEmpty => title.trim().isEmpty && org.trim().isEmpty;

  Map<String, dynamic> toJson() =>
      {'title': title, 'org': org, 'period': period, 'points': points};
  factory CvExperience.fromJson(Map<String, dynamic> j) => CvExperience(
        title: j['title'] ?? '',
        org: j['org'] ?? '',
        period: j['period'] ?? '',
        points: j['points'] ?? '',
      );
}

class CvEducation {
  CvEducation(
      {this.degree = '',
      this.institute = '',
      this.years = '',
      this.result = '',
      this.passYear = ''});
  String degree, institute, years, result, passYear;

  bool get isEmpty => degree.trim().isEmpty && institute.trim().isEmpty;

  Map<String, dynamic> toJson() => {
        'degree': degree,
        'institute': institute,
        'years': years,
        'result': result,
        'passYear': passYear,
      };
  factory CvEducation.fromJson(Map<String, dynamic> j) => CvEducation(
        degree: j['degree'] ?? '',
        institute: j['institute'] ?? '',
        years: j['years'] ?? '',
        result: j['result'] ?? '',
        passYear: j['passYear'] ?? '',
      );
}

/// Everything on the CV. Kept only on the student's own phone.
class CvData {
  String name = '';
  String headline = '';
  String photoPath = '';
  String mobile = '';
  String email = '';
  String address = '';
  String summary = '';
  String skills = '';
  String languages = '';
  String interests = '';
  String reference = '';
  List<CvExperience> experiences = [CvExperience()];
  List<CvEducation> educations = [CvEducation()];

  static const _key = 'cv_draft_v1';

  Map<String, dynamic> toJson() => {
        'name': name,
        'headline': headline,
        'photoPath': photoPath,
        'mobile': mobile,
        'email': email,
        'address': address,
        'summary': summary,
        'skills': skills,
        'languages': languages,
        'interests': interests,
        'reference': reference,
        'experiences': experiences.map((e) => e.toJson()).toList(),
        'educations': educations.map((e) => e.toJson()).toList(),
      };

  static CvData fromJson(Map<String, dynamic> j) {
    final d = CvData()
      ..name = j['name'] ?? ''
      ..headline = j['headline'] ?? ''
      ..photoPath = j['photoPath'] ?? ''
      ..mobile = j['mobile'] ?? ''
      ..email = j['email'] ?? ''
      ..address = j['address'] ?? ''
      ..summary = j['summary'] ?? ''
      ..skills = j['skills'] ?? ''
      ..languages = j['languages'] ?? ''
      ..interests = j['interests'] ?? ''
      ..reference = j['reference'] ?? '';
    final ex = (j['experiences'] as List? ?? [])
        .map((e) => CvExperience.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final ed = (j['educations'] as List? ?? [])
        .map((e) => CvEducation.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    d.experiences = ex.isEmpty ? [CvExperience()] : ex;
    d.educations = ed.isEmpty ? [CvEducation()] : ed;
    return d;
  }

  static Future<CvData> load() async {
    final raw = (await SharedPreferences.getInstance()).getString(_key);
    if (raw == null) return CvData();
    try {
      return fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return CvData();
    }
  }

  Future<void> save() async => (await SharedPreferences.getInstance())
      .setString(_key, jsonEncode(toJson()));
}
