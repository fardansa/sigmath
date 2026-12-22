import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Skala tipografi sigmath.
/// Plus Jakarta Sans untuk antarmuka, Red Hat Mono untuk rumus/koordinat.
/// Font dibundel lokal di assets/fonts/.
class AppTypography {
  AppTypography._();

  static const String interfaceFontFamily = 'Plus Jakarta Sans';
  static const String mathFontFamily = 'Red Hat Mono';

  static const TextStyle headlineLg = TextStyle(
    fontFamily: interfaceFontFamily,
    fontSize: 24,
    height: 32 / 24,
    fontWeight: FontWeight.w700,
    color: AppColors.navy,
  );

  static const TextStyle headlineMd = TextStyle(
    fontFamily: interfaceFontFamily,
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w700,
    color: AppColors.navy,
  );

  static const TextStyle titleMd = TextStyle(
    fontFamily: interfaceFontFamily,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: AppColors.navy,
  );

  static const TextStyle bodyLg = TextStyle(
    fontFamily: interfaceFontFamily,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    color: AppColors.navy,
  );

  static const TextStyle bodyMd = TextStyle(
    fontFamily: interfaceFontFamily,
    fontSize: 15,
    height: 23 / 15,
    fontWeight: FontWeight.w400,
    color: AppColors.onSurfaceVariant,
  );

  static const TextStyle labelLg = TextStyle(
    fontFamily: interfaceFontFamily,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    color: AppColors.navy,
  );

  static const TextStyle labelSm = TextStyle(
    fontFamily: interfaceFontFamily,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
    color: AppColors.onSurfaceVariant,
  );

  static const TextStyle mathLg = TextStyle(
    fontFamily: mathFontFamily,
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w600,
    fontFeatures: [FontFeature.tabularFigures()],
    color: AppColors.navy,
  );

  static const TextStyle mathMd = TextStyle(
    fontFamily: mathFontFamily,
    fontSize: 15,
    height: 22 / 15,
    fontWeight: FontWeight.w500,
    fontFeatures: [FontFeature.tabularFigures()],
    color: AppColors.navy,
  );
}
