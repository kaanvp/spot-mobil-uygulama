// lib/core/theme/app_text_styles.dart

import 'package:flutter/material.dart';
import 'app_colors.dart';

abstract class AppTextStyles {
  static const headingOnDark = TextStyle(
    color: Colors.white,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    fontFamily: 'PlusJakartaSans',
  );

  static TextStyle bodySecOnDark = TextStyle(
    color: AppColors.textSecOnDark,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    fontFamily: 'DMSans',
  );

  static const sectionTitle = TextStyle(
    color: Color(0xFF1A1A2E),
    fontSize: 17,
    fontWeight: FontWeight.w700,
    fontFamily: 'PlusJakartaSans',
  );

  static TextStyle bodyPrimary = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    fontFamily: 'DMSans',
  );
}