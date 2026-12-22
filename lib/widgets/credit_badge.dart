import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/language.dart';

/// Small highlighted credit at the bottom of the dashboard.
class CreditBadge extends StatelessWidget {
  const CreditBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(1.6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(colors: [
            Color(0xFF3B7AD6),
            Color(0xFF8B5CF6),
            Color(0xFFE5569A),
          ]),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.18),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 9, 16, 9),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.headerGradient,
                ),
                child: const Icon(Icons.school_rounded,
                    color: Colors.white, size: 18),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.tr(
                          'ভালোবাসা দিয়ে তৈরি করেছেন', 'Lovingly made by'),
                      style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                          height: 1.2),
                    ),
                    Text(
                      context.tr(
                          'বাংলা বিভাগ, অনার্স ২০২০-২০২১ শিক্ষাবর্ষের শিক্ষার্থীরা',
                          'Bangla Dept., Honours 2020-21 session students'),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.favorite_rounded,
                  color: AppColors.logoPink, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}
