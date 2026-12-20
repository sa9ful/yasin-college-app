import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_theme.dart';
import '../core/language.dart';

/// The EN | BN pill switch from the top-right corner.
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = LanguageScope.of(context);
    final lang = controller.value;

    Widget option(AppLang value, String label, String font) {
      final selected = lang == value;
      return GestureDetector(
        onTap: () => controller.set(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    )
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: font,
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: selected ? Colors.white : AppColors.primaryDark,
            ),
          ),
        ),
      );
    }

    return Semantics(
      label: 'Language',
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: AppColors.sky,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            option(AppLang.en, 'EN', AppFonts.english),
            option(AppLang.bn, 'বাং', AppFonts.bangla),
          ],
        ),
      ),
    );
  }
}
