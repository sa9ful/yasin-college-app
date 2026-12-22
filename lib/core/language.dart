import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLang { bn, en }

/// Holds the selected language (Bangla by default) and remembers it.
class LanguageController extends ValueNotifier<AppLang> {
  LanguageController([super.value = AppLang.bn]);

  static const _key = 'app_lang';

  static Future<LanguageController> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_key);
      return LanguageController(saved == 'en' ? AppLang.en : AppLang.bn);
    } catch (_) {
      return LanguageController();
    }
  }

  Future<void> set(AppLang lang) async {
    value = lang;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, lang.name);
    } catch (_) {}
  }
}

/// Makes the [LanguageController] available to the widget tree.
class LanguageScope extends InheritedNotifier<LanguageController> {
  const LanguageScope({
    super.key,
    required LanguageController controller,
    required super.child,
  }) : super(notifier: controller);

  static LanguageController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LanguageScope>()!.notifier!;
}

extension LangContext on BuildContext {
  AppLang get lang => LanguageScope.of(this).value;
  bool get isBn => lang == AppLang.bn;

  /// Pick the Bangla or English text for the current language.
  String tr(String bn, String en) => isBn ? bn : en;
}

const _bnDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

String toBnDigits(String input) => input.replaceAllMapped(
    RegExp(r'[0-9]'), (m) => _bnDigits[int.parse(m[0]!)]);

const _bnMonths = [
  'জানুয়ারি',
  'ফেব্রুয়ারি',
  'মার্চ',
  'এপ্রিল',
  'মে',
  'জুন',
  'জুলাই',
  'আগস্ট',
  'সেপ্টেম্বর',
  'অক্টোবর',
  'নভেম্বর',
  'ডিসেম্বর',
];
const _enMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "২০ ডিসেম্বর ২০২৬" or "20 Dec 2026".
String formatDate(DateTime d, AppLang lang) {
  if (lang == AppLang.bn) {
    return '${toBnDigits('${d.day}')} ${_bnMonths[d.month - 1]} ${toBnDigits('${d.year}')}';
  }
  return '${d.day} ${_enMonths[d.month - 1]} ${d.year}';
}

/// Number in the current language's digits.
String formatNumber(num n, AppLang lang) =>
    lang == AppLang.bn ? toBnDigits('$n') : '$n';
