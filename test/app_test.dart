import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yasin_college/app.dart';
import 'package:yasin_college/core/language.dart';
import 'package:yasin_college/screens/home_screen.dart';
import 'package:yasin_college/screens/notices_screen.dart';

void main() {
  testWidgets('splash animation leads to the dashboard', (tester) async {
    await tester.pumpWidget(YasinCollegeApp(language: LanguageController()));
    expect(find.byType(HomeScreen), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('কলেজ নোটিশ'), findsOneWidget);
  });

  testWidgets('language toggle switches to English', (tester) async {
    await tester.pumpWidget(YasinCollegeApp(
        language: LanguageController(), home: const HomeScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('Notices'), findsOneWidget);
    expect(find.text('Govt. Yasin College, Faridpur'), findsOneWidget);
  });

  testWidgets('notice tabs filter by category and search works',
      (tester) async {
    await tester.pumpWidget(YasinCollegeApp(
        language: LanguageController(), home: const NoticesScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(Tab, 'ডিগ্রি'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ডিগ্রি (পাস) ২য় বর্ষ'), findsWidgets);
    expect(find.textContaining('এইচএসসি পরীক্ষার্থীদের'), findsNothing);

    await tester.tap(find.widgetWithText(Tab, 'সব'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'প্রবেশপত্র');
    await tester.pumpAndSettle();
    expect(find.textContaining('এইচএসসি পরীক্ষার্থীদের'), findsWidgets);
    expect(find.textContaining('বিজয় দিবস'), findsNothing);
  });
}
