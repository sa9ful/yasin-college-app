// v1.6 pages. Renders app screens to PNG for previews: flutter test test_screens
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yasin_college/app.dart';
import 'package:yasin_college/core/language.dart';
import 'package:yasin_college/screens/home_screen.dart';
import 'package:yasin_college/screens/notices_screen.dart';
import 'package:yasin_college/auth/auth_service.dart';
import 'package:yasin_college/data/admission_service.dart';
import 'package:yasin_college/screens/admin/login_screen.dart';
import 'package:yasin_college/screens/admission/admission_screen.dart';
import 'package:yasin_college/screens/admission/admission_payment_screen.dart';
import 'package:yasin_college/screens/admission/form_download_screen.dart';
import 'package:yasin_college/screens/admission/invoice_check_screen.dart';
import 'package:yasin_college/screens/admission/admission_form_doc.dart';
import 'package:yasin_college/screens/admission/invoice_doc.dart';
import 'package:yasin_college/screens/payfee/pay_fee_screen.dart';
import 'package:yasin_college/screens/suggest/suggest_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  testWidgets('v16', (tester) async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    await shot(tester, 'v16_home', const HomeScreen(), height: 1350);
    await shot(tester, 'v16_notices', const NoticesScreen(), height: 1000);
    await shot(tester, 'v16_admission', const AdmissionScreen(), height: 1000);
    await shot(tester, 'v16_adm_pay', const AdmissionPaymentScreen());
    await shot(tester, 'v16_form_dl', const FormDownloadScreen());
    await shot(tester, 'v16_invoice', const InvoiceCheckScreen());
    await shot(tester, 'v16_payfee', const PayFeeScreen(), height: 1000);
    await shot(tester, 'v16_suggest', const SuggestScreen());
    AuthService.firebaseReady = true;
    await shot(tester, 'v16_login', const LoginScreen());
    AuthService.firebaseReady = false;
    final a = Admission('123456_01712345678', {
      'level': 2, 'levelBn': 'অনার্স', 'session': '2025-2026',
      'department': 'বাংলা', 'className': '১ম বর্ষ', 'prevExam': 'এইচএসসি',
      'gpa': '4.50', 'prevRoll': '345678', 'passYear': '2025',
      'nameBn': 'মোঃ রহিম উদ্দিন', 'nameEn': 'Md. Rahim Uddin',
      'father': 'মোঃ করিম উদ্দিন', 'mother': 'রহিমা বেগম', 'dob': '05-03-2007',
      'gender': 'পুরুষ', 'religion': 'ইসলাম', 'mobile': '01712345678',
      'presentAddress': 'গ্রাম: টেপাখোলা, ডাকঘর: ফরিদপুর সদর, জেলা: ফরিদপুর',
      'permanentAddress': 'গ্রাম: টেপাখোলা, ডাকঘর: ফরিদপুর সদর, জেলা: ফরিদপুর',
      'admissionRoll': '123456', 'guardian': 'মোঃ করিম উদ্দিন',
      'guardianMobile': '01812345678', 'quota': 'নেই', 'status': 'pending',
    });
    await shot(tester, 'v16_form_doc', AdmissionFormDoc(admission: a), height: 1100);
    await shot(tester, 'v16_invoice_doc', InvoiceDoc(typeBn: 'ভর্তি ফি', items: [
      {'id': 'AbCdEfGh123', 'feeBn': 'ভর্তি ফি (অনার্স)', 'amount': 4550, 'method': 'bkash',
       'trxId': 'BKX92JD7QK', 'name': 'মোঃ রহিম উদ্দিন', 'roll': '123456',
       'mobile': '01712345678', 'level': 'অনার্স', 'department': 'বাংলা',
       'className': '১ম বর্ষ', 'session': '2025-2026'},
    ]), height: 900);
  });
}
