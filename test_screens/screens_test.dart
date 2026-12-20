// Renders app screens to PNG for previews: flutter test test_screens
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yasin_college/app.dart';
import 'package:yasin_college/core/language.dart';
import 'package:yasin_college/screens/about_screen.dart';
import 'package:yasin_college/screens/home_screen.dart';
import 'package:yasin_college/screens/notice_detail_screen.dart';
import 'package:yasin_college/screens/notices_screen.dart';
import 'package:yasin_college/screens/splash_screen.dart';
import 'package:yasin_college/data/repositories.dart';

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    loader.addFont(File(f).readAsBytes().then((b) => ByteData.sublistView(b)));
  }
  await loader.load();
}

void main() {
  final out = Platform.environment['SHOTS_DIR'] ?? 'build/screens';
  setUpAll(() async {
    await _font('Kalpurush', ['assets/fonts/Kalpurush.ttf']);
    await _font('Carlito',
        ['assets/fonts/Carlito-Regular.ttf', 'assets/fonts/Carlito-Bold.ttf']);
    final flutterRoot = Platform.environment['FLUTTER_ROOT']!;
    await _font('MaterialIcons', [
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'
    ]);
    Directory(out).createSync(recursive: true);
  });

  Future<void> shot(WidgetTester tester, String name, Widget home,
      {AppLang lang = AppLang.bn,
      Duration? pumpFor,
      double height = 900}) async {
    tester.view.physicalSize = Size(412 * 2.5, height * 2.5);
    tester.view.devicePixelRatio = 2.5;
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: YasinCollegeApp(language: LanguageController(lang), home: home),
    ));
    if (pumpFor != null) {
      await tester.pump(pumpFor);
    } else {
      await tester.pumpAndSettle();
    }
    await tester.runAsync(() async {
      for (final el in find.byType(Image).evaluate()) {
        final img = el.widget as Image;
        await precacheImage(img.image, el);
      }
    });
    await tester.pump();
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2.5);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  testWidgets('screens', (tester) async {
    await shot(tester, '1_splash', const SplashScreen(),
        pumpFor: const Duration(milliseconds: 2500));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
    await shot(tester, '2_home_bn', const HomeScreen(), height: 1250);
    await shot(tester, '3_home_en', const HomeScreen(),
        lang: AppLang.en, height: 1250);
    await shot(tester, '4_notices', const NoticesScreen());
    final first = (await noticeRepository.watchNotices().first).first;
    await shot(tester, '5_notice_detail', NoticeDetailScreen(notice: first));
    await shot(tester, '6_about', const AboutScreen(), height: 1300);
  });
}
