import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Typography scale tailored for Tamil and English outdoor legibility.
abstract final class AppTypography {
  static const TextStyle displayTitle = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w800,
    height: 1.25,
    color: AppColors.primary,
  );

  static const TextStyle headlineMd = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.35,
    color: AppColors.onSurface,
  );

  static const TextStyle titleMd = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.4,
    color: AppColors.onSurface,
  );

  static const TextStyle bodyMd = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.45,
    color: AppColors.onSurfaceVariant,
  );

  static const TextStyle labelSm = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.onSurfaceVariant,
  );
}
