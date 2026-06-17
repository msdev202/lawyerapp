import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTextStyles {
  AppTextStyles._();

  static const TextStyle heading1 = TextStyle(
    fontSize: 28, fontWeight: FontWeight.w700,
    color: AppColors.navyPrimary, letterSpacing: -0.5,
  );
  static const TextStyle heading2 = TextStyle(
    fontSize: 22, fontWeight: FontWeight.w700,
    color: AppColors.navyPrimary, letterSpacing: -0.3,
  );
  static const TextStyle heading3 = TextStyle(
    fontSize: 18, fontWeight: FontWeight.w600,
    color: AppColors.navyPrimary,
  );
  static const TextStyle heading4 = TextStyle(
    fontSize: 16, fontWeight: FontWeight.w600,
    color: AppColors.slate900,
  );
  static const TextStyle bodyLarge = TextStyle(
    fontSize: 16, fontWeight: FontWeight.w400,
    color: AppColors.slate900, height: 1.5,
  );
  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14, fontWeight: FontWeight.w400,
    color: AppColors.slate900, height: 1.5,
  );
  static const TextStyle bodySmall = TextStyle(
    fontSize: 12, fontWeight: FontWeight.w400,
    color: AppColors.slate500,
  );
  static const TextStyle buttonText = TextStyle(
    fontSize: 16, fontWeight: FontWeight.w600,
    color: AppColors.white, letterSpacing: 0.3,
  );
  static const TextStyle buttonTextDark = TextStyle(
    fontSize: 16, fontWeight: FontWeight.w600,
    color: AppColors.navyPrimary, letterSpacing: 0.3,
  );
  static const TextStyle caption = TextStyle(
    fontSize: 11, fontWeight: FontWeight.w400,
    color: AppColors.slate500, letterSpacing: 0.2,
  );
  static const TextStyle label = TextStyle(
    fontSize: 12, fontWeight: FontWeight.w600,
    color: AppColors.slate500, letterSpacing: 0.5,
  );
  static const TextStyle goldAccent = TextStyle(
    fontSize: 14, fontWeight: FontWeight.w600,
    color: AppColors.gold,
  );
  static const TextStyle navyLink = TextStyle(
    fontSize: 14, fontWeight: FontWeight.w600,
    color: AppColors.navyLight,
    decoration: TextDecoration.underline,
  );
}
