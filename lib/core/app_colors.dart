import 'package:flutter/material.dart';

/// Light, premium blue palette taken from the college logo's blue.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF2F6BC4); // soft royal blue
  static const Color primaryDark =
      Color(0xFF1F4E96); // headings, logo ring blue
  static const Color primaryLight = Color(0xFF6FA3E8);
  static const Color sky = Color(0xFFE6F0FC); // tiles, chips
  static const Color background = Color(0xFFF5F9FF); // page background
  static const Color surface = Colors.white;
  static const Color border = Color(0xFFDCE7F7);

  static const Color textPrimary = Color(0xFF14233C);
  static const Color textSecondary = Color(0xFF5B6B84);

  // Accents from the logo, used sparingly.
  static const Color logoGreen = Color(0xFF169B47);
  static const Color logoPink = Color(0xFFE5569A);
  static const Color pinned = Color(0xFFE59A1A);
  static const Color newBadge = Color(0xFFE0457B);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3B7AD6), Color(0xFF5E9CEB)],
  );

  static const LinearGradient splashGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFFFF), Color(0xFFEAF3FF), Color(0xFFD6E7FD)],
  );
}
