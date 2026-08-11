import 'package:flutter/material.dart';

/// Design System Spacing Grid (4, 8, 12, 16, 20, 24, 32, 40, 48, 64)
class AppSpacing {
  AppSpacing._();

  static const double xxxs = 4.0;
  static const double xxs = 8.0;
  static const double xs = 12.0;
  static const double sm = 16.0;
  static const double md = 20.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 40.0;
  static const double xxxl = 48.0;
  static const double huge = 64.0;

  // EdgeInsets Helpers
  static const EdgeInsets p4 = EdgeInsets.all(xxxs);
  static const EdgeInsets p8 = EdgeInsets.all(xxs);
  static const EdgeInsets p12 = EdgeInsets.all(xs);
  static const EdgeInsets p16 = EdgeInsets.all(sm);
  static const EdgeInsets p20 = EdgeInsets.all(md);
  static const EdgeInsets p24 = EdgeInsets.all(lg);
  static const EdgeInsets p32 = EdgeInsets.all(xl);

  // Vertical Gaps
  static const SizedBox gapV4 = SizedBox(height: xxxs);
  static const SizedBox gapV8 = SizedBox(height: xxs);
  static const SizedBox gapV12 = SizedBox(height: xs);
  static const SizedBox gapV16 = SizedBox(height: sm);
  static const SizedBox gapV20 = SizedBox(height: md);
  static const SizedBox gapV24 = SizedBox(height: lg);
  static const SizedBox gapV32 = SizedBox(height: xl);
  static const SizedBox gapV40 = SizedBox(height: xxl);
  static const SizedBox gapV48 = SizedBox(height: xxxl);
  static const SizedBox gapV64 = SizedBox(height: huge);

  // Horizontal Gaps
  static const SizedBox gapH4 = SizedBox(width: xxxs);
  static const SizedBox gapH8 = SizedBox(width: xxs);
  static const SizedBox gapH12 = SizedBox(width: xs);
  static const SizedBox gapH16 = SizedBox(width: sm);
  static const SizedBox gapH20 = SizedBox(width: md);
  static const SizedBox gapH24 = SizedBox(width: lg);
  static const SizedBox gapH32 = SizedBox(width: xl);

  // Radius Constants
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double radiusXl = 24.0;
  static const double radiusFull = 999.0;
}
