import 'package:flutter/material.dart';

import 'core/app_theme.dart';
import 'core/language.dart';
import 'screens/splash_screen.dart';

class YasinCollegeApp extends StatelessWidget {
  const YasinCollegeApp({super.key, required this.language, this.home});

  final LanguageController language;

  /// Lets tests start on a screen other than the splash.
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return LanguageScope(
      controller: language,
      child: ValueListenableBuilder<AppLang>(
        valueListenable: language,
        builder: (context, lang, _) => MaterialApp(
          scrollBehavior: const _NoStretchScroll(),
          title: lang == AppLang.bn ? 'ইয়াছিন কলেজ' : 'Yasin College',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(lang),
          home: home ?? const SplashScreen(),
        ),
      ),
    );
  }
}

/// No rubber-band stretch or bounce when a list is pulled past its end.
class _NoStretchScroll extends MaterialScrollBehavior {
  const _NoStretchScroll();

  @override
  Widget buildOverscrollIndicator(
          BuildContext context, Widget child, ScrollableDetails details) =>
      child;

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();
}
