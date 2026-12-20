// Google Play listing pictures: flutter test test_screens/store_test.dart
// Output: build/store/ (feature graphic 1024x500, phone shots 1080x1920).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yasin_college/app.dart';
import 'package:yasin_college/core/language.dart';
import 'package:yasin_college/screens/about_screen.dart';
import 'package:yasin_college/screens/home_screen.dart';
import 'package:yasin_college/screens/notices_screen.dart';
import 'package:yasin_college/screens/student_corner_screen.dart';
import 'package:yasin_college/screens/cv/cv_form_screen.dart';

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    loader.addFont(File(f).readAsBytes().then((b) => ByteData.sublistView(b)));
  }
  await loader.load();
}

void main() {
  const out = 'build/store';
  setUpAll(() async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    await _font('Kalpurush', ['assets/fonts/Kalpurush.ttf']);
    await _font('Carlito',
        ['assets/fonts/Carlito-Regular.ttf', 'assets/fonts/Carlito-Bold.ttf']);
    final flutterRoot = Platform.environment['FLUTTER_ROOT']!;
    await _font('MaterialIcons', [
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'
    ]);
    Directory(out).createSync(recursive: true);
  });

  Future<void> render(WidgetTester tester, String name, Widget child,
      Size logical, double ratio) async {
    tester.view.physicalSize = logical * ratio;
    tester.view.devicePixelRatio = ratio;
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: child));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      for (final el in find.byType(Image).evaluate()) {
        await precacheImage((el.widget as Image).image, el);
      }
    });
    await tester.pump();
    await tester.runAsync(() async {
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: ratio);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  testWidgets('store pictures', (tester) async {
    Widget app(Widget home, [AppLang lang = AppLang.bn]) =>
        YasinCollegeApp(language: LanguageController(lang), home: home);
    const phone = Size(432, 768);
    await render(tester, 'phone_1_home', app(const HomeScreen()), phone, 2.5);
    await render(tester, 'phone_2_notices', app(const NoticesScreen()), phone, 2.5);
    await render(tester, 'phone_3_student_corner',
        app(const StudentCornerScreen()), phone, 2.5);
    await render(tester, 'phone_4_cv', app(const CvFormScreen()), phone, 2.5);
    await render(tester, 'phone_5_about', app(const AboutScreen()), phone, 2.5);
    await render(tester, 'phone_6_home_en',
        app(const HomeScreen(), AppLang.en), phone, 2.5);

    await render(
      tester,
      'feature_graphic_1024x500',
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1F4E96), Color(0xFF3B7AD6), Color(0xFF6FA3E8)],
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 56),
          child: Row(children: [
            Container(
              width: 250,
              height: 250,
              decoration: const BoxDecoration(
                  color: Colors.white, shape: BoxShape.circle),
              padding: const EdgeInsets.all(10),
              child: Image.asset('assets/images/logo.png'),
            ),
            const SizedBox(width: 44),
            const Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('সরকারী ইয়াছিন কলেজ',
                      style: TextStyle(
                          fontFamily: 'Kalpurush',
                          fontSize: 50,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.none)),
                  Text('ফরিদপুর  |  স্থাপিত ১৯৬৮',
                      style: TextStyle(
                          fontFamily: 'Kalpurush',
                          fontSize: 28,
                          color: Color(0xFFE6F0FC),
                          decoration: TextDecoration.none)),
                  SizedBox(height: 18),
                  Text('নোটিশ  |  শিক্ষার্থী কর্নার  |  ফ্রি সিভি',
                      style: TextStyle(
                          fontFamily: 'Kalpurush',
                          fontSize: 26,
                          color: Color(0xFFFAD592),
                          decoration: TextDecoration.none)),
                ],
              ),
            ),
          ]),
        ),
      ),
      const Size(1024, 500),
      1,
    );
  });
}
