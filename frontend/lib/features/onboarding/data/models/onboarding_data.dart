import 'package:flutter/material.dart';

class OnboardingPageData {
  final String title;
  final String subtitle;
  final String imageAsset;
  final Color? backgroundColor;

  const OnboardingPageData({
    required this.title,
    required this.subtitle,
    required this.imageAsset,
    this.backgroundColor,
  });
}
