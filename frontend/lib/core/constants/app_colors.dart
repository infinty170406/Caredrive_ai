import 'package:flutter/material.dart';

/// CareDrive IA Official Palette System (Material M3 & Medical AI Compliant)
class AppColors {
  AppColors._();

  // Official Brand Palette
  static const Color primaryNavy = Color(0xFF082548);
  static const Color mainBlue = Color(0xFF1565C0);
  static const Color secondaryBlue = Color(0xFF2E86DE);
  static const Color mainGreen = Color(0xFF2E9E35);
  static const Color secondaryGreen = Color(0xFF56C271);

  // M3 Core Mappings
  static const Color primary = Color(0xFF082548);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFFE2ECF8);
  static const Color onPrimaryContainer = Color(0xFF082548);

  static const Color secondary = Color(0xFF2E9E35);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color secondaryContainer = Color(0xFFE5F6E7);
  static const Color onSecondaryContainer = Color(0xFF0A4410);

  static const Color tertiary = Color(0xFF1565C0);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color tertiaryContainer = Color(0xFFE3F0FD);
  static const Color onTertiaryContainer = Color(0xFF0D3B72);

  // Background & Surfaces
  static const Color background = Color(0xFFF6F8FB);
  static const Color onBackground = Color(0xFF10233F);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color onSurface = Color(0xFF10233F);
  static const Color surfaceVariant = Color(0xFFEDF2F7);
  static const Color onSurfaceVariant = Color(0xFF65748B);

  static const Color surfaceContainerHighest = Color(0xFFE2E8F0);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF8FAFC);
  static const Color surfaceContainer = Color(0xFFEDF2F7);
  static const Color primaryFixed = Color(0xFFE2ECF8);
  static const Color primaryFixedDim = Color(0xFFB3DAFF);
  static const Color onPrimaryFixed = Color(0xFF082548);
  static const Color onPrimaryFixedVariant = Color(0xFF082548);
  static const Color inverseSurface = Color(0xFF10233F);
  static const Color inversePrimary = Color(0xFF2E86DE);

  static const Color outline = Color(0xFFCBD5E1);
  static const Color outlineVariant = Color(0xFFE2E8F0);

  // Semantic Status Colors
  static const Color success = Color(0xFF2E9E35);
  static const Color onSuccess = Color(0xFFFFFFFF);
  static const Color successContainer = Color(0xFFE5F6E7);
  static const Color onSuccessContainer = Color(0xFF0A4410);

  static const Color error = Color(0xFFD32F2F);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFDE8E8);
  static const Color onErrorContainer = Color(0xFF7A1010);

  static const Color warning = Color(0xFFF9A825);
  static const Color onWarning = Color(0xFFFFFFFF);
  static const Color warningContainer = Color(0xFFFFF8E1);
  static const Color onWarningContainer = Color(0xFF6D4C00);

  // Typography & Text
  static const Color textMain = Color(0xFF10233F);
  static const Color textDark = Color(0xFF10233F);
  static const Color textSecondary = Color(0xFF65748B);
  static const Color primaryBlue = Color(0xFF1565C0);

  // AI Gradient Glow Accents
  static const LinearGradient aiGradient = LinearGradient(
    colors: [Color(0xFF082548), Color(0xFF1565C0), Color(0xFF2E86DE)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient successGradient = LinearGradient(
    colors: [Color(0xFF2E9E35), Color(0xFF56C271)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient surfaceGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFF6F8FB)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
