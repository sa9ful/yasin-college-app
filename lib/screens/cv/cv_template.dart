import 'dart:io';

import 'package:flutter/material.dart';

import 'cv_data.dart';

/// The fixed CV design: dark teal sidebar with photo, contact, skills,
/// languages and interests; yellow header with name and title; summary,
/// experience, education and reference on the right.
///
/// Drawn at A4 width (595 points). It grows taller if the content is long.
class CvTemplate extends StatelessWidget {
  const CvTemplate({super.key, required this.data});

  final CvData data;

  static const double pageWidth = 595;
  static const double pageHeight = 842;
  static const double _side = 205;

  static const _teal1 = Color(0xFF0B4F6C);
  static const _teal2 = Color(0xFF07344A);
  static const _yellow = Color(0xFFF5B83D);
  static const _navy = Color(0xFF0A3D5C);
  static const _red = Color(0xFFE4553B);
  static const _cardBg = Color(0xFFF3F7FA);
  static const _grey = Color(0xFF6B7785);
  static const _body = Color(0xFF2B3440);

  static const _font = 'Carlito';
  static const _fallback = ['Kalpurush'];

  static TextStyle _t(double size,
          {Color color = _body,
          FontWeight weight = FontWeight.w400,
          double spacing = 0,
          double height = 1.35,
          FontStyle? style}) =>
      TextStyle(
        fontFamily: _font,
        fontFamilyFallback: _fallback,
        fontSize: size,
        color: color,
        fontWeight: weight,
        letterSpacing: spacing,
        height: height,
        fontStyle: style,
        decoration: TextDecoration.none,
      );

  @override
  Widget build(BuildContext context) {
    final d = data;
    return MediaQuery(
      data: const MediaQueryData(textScaler: TextScaler.noScaling),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Container(
          width: pageWidth,
          constraints: const BoxConstraints(minHeight: pageHeight),
          color: Colors.white,
          child: Stack(
            children: [
              const Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: _side,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [_teal1, _teal2],
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: pageHeight),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: _side, child: _sidebar(d)),
                    Expanded(child: _main(d)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Sidebar ----------

  Widget _sidebar(CvData d) {
    final contact = <Widget>[
      if (d.mobile.trim().isNotEmpty) ..._contact('MOBILE', d.mobile),
      if (d.email.trim().isNotEmpty) ..._contact('E-MAIL', d.email),
      if (d.address.trim().isNotEmpty) ..._contact('ADDRESS', d.address),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: _photo(d)),
          const SizedBox(height: 22),
          if (contact.isNotEmpty) ...[_sideTitle('CONTACT'), ...contact],
          if (linesOf(d.skills).isNotEmpty) ...[
            const SizedBox(height: 6),
            _sideTitle('CORE SKILLS'),
            ..._sideList(linesOf(d.skills)),
          ],
          if (linesOf(d.languages).isNotEmpty) ...[
            const SizedBox(height: 12),
            _sideTitle('LANGUAGES'),
            ..._sideList(linesOf(d.languages)),
          ],
          if (linesOf(d.interests).isNotEmpty) ...[
            const SizedBox(height: 12),
            _sideTitle('INTERESTS'),
            ..._sideList(linesOf(d.interests)),
          ],
        ],
      ),
    );
  }

  Widget _photo(CvData d) {
    final file = d.photoPath.isEmpty ? null : File(d.photoPath);
    final has = file != null && file.existsSync();
    return Container(
      width: 106,
      height: 132,
      decoration: BoxDecoration(
        color: const Color(0xFFDCE3EA),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: _yellow, width: 3),
      ),
      clipBehavior: Clip.antiAlias,
      child: has
          ? Image.file(file, fit: BoxFit.cover)
          : const Icon(Icons.person_rounded,
              size: 70, color: Color(0xFF9AA8B6)),
    );
  }

  Widget _sideTitle(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(text,
                style: _t(11.5,
                    color: _yellow, weight: FontWeight.w700, spacing: 1.6)),
            const SizedBox(height: 5),
            Container(height: 0.8, color: _yellow),
          ],
        ),
      );

  List<Widget> _contact(String label, String value) => [
        Text(label,
            style:
                _t(7.5, color: _yellow, weight: FontWeight.w700, spacing: 1.1)),
        const SizedBox(height: 1),
        Text(value.trim(), style: _t(9.5, color: Colors.white)),
        const SizedBox(height: 9),
      ];

  List<Widget> _sideList(List<String> items) => [
        for (final s in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 4.5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 4.2, right: 9),
                  width: 4.5,
                  height: 4.5,
                  decoration: const BoxDecoration(
                      color: _yellow, shape: BoxShape.circle),
                ),
                Expanded(child: Text(s, style: _t(9.2, color: Colors.white))),
              ],
            ),
          ),
      ];

  // ---------- Main column ----------

  Widget _main(CvData d) {
    final exp = d.experiences.where((e) => !e.isEmpty).toList();
    final edu = d.educations.where((e) => !e.isEmpty).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: 100),
          padding: const EdgeInsets.fromLTRB(30, 22, 24, 18),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFF5B83D), Color(0xFFFAD592)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(d.name.trim().isEmpty ? 'Your Name' : d.name.trim(),
                  style: _t(27,
                      color: _navy, weight: FontWeight.w700, height: 1.1)),
              if (d.headline.trim().isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(d.headline.trim(),
                    style: _t(10.5,
                        color: const Color(0xFF0E5A7E),
                        weight: FontWeight.w700)),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(30, 16, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (d.summary.trim().isNotEmpty) ...[
                _mainTitle('PROFESSIONAL SUMMARY'),
                Text(d.summary.trim(),
                    textAlign: TextAlign.justify, style: _t(9.4, height: 1.5)),
                const SizedBox(height: 14),
              ],
              if (exp.isNotEmpty) ...[
                _mainTitle('EXPERIENCE'),
                for (final e in exp) _experience(e),
                const SizedBox(height: 8),
              ],
              if (edu.isNotEmpty) ...[
                _mainTitle('EDUCATION'),
                for (final e in edu) _education(e),
                const SizedBox(height: 8),
              ],
              _mainTitle('REFERENCE'),
              Text(
                  d.reference.trim().isEmpty
                      ? 'Able to provide if asked.'
                      : d.reference.trim(),
                  style: _t(9.4, style: FontStyle.italic)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _mainTitle(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                  color: _red, borderRadius: BorderRadius.circular(1.5)),
            ),
            const SizedBox(width: 9),
            Text(text,
                style: _t(12.5,
                    color: _navy, weight: FontWeight.w700, spacing: 1.4)),
            const SizedBox(width: 12),
            Expanded(
                child: Container(height: 0.8, color: const Color(0xFFD5DEE6))),
          ],
        ),
      );

  Widget _pill(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
        decoration: BoxDecoration(
          color: _teal1,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text,
            style: _t(7.8,
                color: Colors.white, weight: FontWeight.w700, height: 1.2)),
      );

  Widget _card(Widget child) => Container(
        margin: const EdgeInsets.only(bottom: 6),
        decoration: const BoxDecoration(
          color: _cardBg,
          border: Border(left: BorderSide(color: _red, width: 3)),
        ),
        padding: const EdgeInsets.fromLTRB(13, 8, 9, 8),
        child: child,
      );

  Widget _experience(CvExperience e) {
    final points = linesOf(e.points);
    return _card(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(e.title.trim(),
                  style: _t(10.8, color: _navy, weight: FontWeight.w700)),
            ),
            if (e.period.trim().isNotEmpty) _pill(e.period.trim()),
          ],
        ),
        if (e.org.trim().isNotEmpty)
          Text(e.org.trim(), style: _t(9, color: _grey)),
        if (points.isNotEmpty) const SizedBox(height: 3),
        for (final p in points)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 4.5, right: 6, left: 1),
                  width: 3.4,
                  height: 3.4,
                  decoration:
                      const BoxDecoration(color: _red, shape: BoxShape.circle),
                ),
                Expanded(child: Text(p, style: _t(8.8))),
              ],
            ),
          ),
      ],
    ));
  }

  Widget _education(CvEducation e) {
    final parts = [e.institute.trim(), e.years.trim()]
        .where((s) => s.isNotEmpty)
        .join(' · ');
    return _card(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(e.degree.trim(),
                  style: _t(10.8, color: _navy, weight: FontWeight.w700)),
            ),
            if (e.passYear.trim().isNotEmpty) _pill(e.passYear.trim()),
          ],
        ),
        Text.rich(TextSpan(children: [
          TextSpan(text: parts, style: _t(9, color: _grey)),
          if (e.result.trim().isNotEmpty) ...[
            if (parts.isNotEmpty)
              TextSpan(text: ' · ', style: _t(9, color: _grey)),
            TextSpan(
                text: e.result.trim(),
                style: _t(9, color: _red, weight: FontWeight.w700)),
          ],
        ])),
      ],
    ));
  }
}
