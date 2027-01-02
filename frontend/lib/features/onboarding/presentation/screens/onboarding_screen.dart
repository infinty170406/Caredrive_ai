import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/tutorial_storage_service.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';

class OnboardingPageData {
  final String badgeText;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> gradientColors;

  const OnboardingPageData({
    required this.badgeText,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradientColors,
  });
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  List<OnboardingPageData> _getPages(BuildContext context) {
    return [
      OnboardingPageData(
        badgeText: AppLocalizations.of(context)!.visionIntelligenteIaBadge,
        title: AppLocalizations.of(context)!.evaluationVisuelleAssisteeParIa,
        subtitle: AppLocalizations.of(context)!.evaluationVisuelleSubtitle,
        icon: Icons.remove_red_eye_rounded,
        gradientColors: const [Color(0xFF082548), Color(0xFF1565C0)],
      ),
      OnboardingPageData(
        badgeText: AppLocalizations.of(context)!.septTestsCertifiesBadge,
        title: AppLocalizations.of(context)!.protocoleMedicalPermisDeConduire,
        subtitle: AppLocalizations.of(context)!.protocoleMedicalSubtitle,
        icon: Icons.verified_user_rounded,
        gradientColors: const [Color(0xFF1565C0), Color(0xFF2E86DE)],
      ),
      OnboardingPageData(
        badgeText: AppLocalizations.of(context)!.accompagnementVocalBadge,
        title: AppLocalizations.of(context)!.guidageVocalEtAnalyseTempsReel,
        subtitle: AppLocalizations.of(context)!.guidageVocalSubtitle,
        icon: Icons.auto_awesome_rounded,
        gradientColors: const [Color(0xFF082548), Color(0xFF2E9E35)],
      ),
      OnboardingPageData(
        badgeText: AppLocalizations.of(context)!.attestationQrCodeBadge,
        title: AppLocalizations.of(context)!.rapportMedicalEtCertificatOfficiel,
        subtitle: AppLocalizations.of(context)!.rapportMedicalSubtitle,
        icon: Icons.workspace_premium_rounded,
        gradientColors: const [Color(0xFF2E9E35), Color(0xFF56C271)],
      ),
    ];
  }

  Future<void> _finishOnboarding() async {
    final storage = ref.read(tutorialStorageProvider);
    await storage.setTutorialCompleted(true);
    if (mounted) {
      context.go('/login');
    }
  }

  void _goNext(int pagesCount) {
    if (_currentPage < pagesCount - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _finishOnboarding();
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = _getPages(context);

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        if (event.logicalKey == LogicalKeyboardKey.arrowRight ||
            event.logicalKey == LogicalKeyboardKey.enter) {
          _goNext(pages.length);
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.arrowLeft &&
            _currentPage > 0) {
          _pageController.previousPage(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          );
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: DesktopCenteredContent(
          maxWidth: 720,
          child: Column(
          children: [
            // Top Bar with Logo and Skip Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Image.asset(
                        'assets/images/logo.png',
                        height: 34,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        AppLocalizations.of(context)!.caredriveIa1,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppColors.primaryNavy,
                        ),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: _finishOnboarding,
                    child: Text(
                      AppLocalizations.of(context)!.passer,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Page View
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (page) => setState(() => _currentPage = page),
                itemCount: pages.length,
                itemBuilder: (context, index) {
                  final item = pages[index];
                  return SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Hero Icon Art Card
                          Container(
                            width: 170,
                            height: 170,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: item.gradientColors,
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: item.gradientColors.first.withValues(alpha: 0.35),
                                  blurRadius: 28,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Icon(
                              item.icon,
                              size: 80,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 36),

                          // Badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.primaryNavy.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.primaryNavy.withValues(alpha: 0.15)),
                            ),
                            child: Text(
                              item.badgeText,
                              style: const TextStyle(
                                color: AppColors.primaryNavy,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Title
                          Text(
                            item.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 25,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textMain,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Subtitle
                          Text(
                            item.subtitle,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // Bottom Navigation Dots & Action Button
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      pages.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _currentPage == index ? 32 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: _currentPage == index
                              ? AppColors.primaryNavy
                              : AppColors.outline,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: CaredriveButton(
                      label: _currentPage == pages.length - 1
                          ? AppLocalizations.of(context)!.seConnecterOuDemarrer
                          : AppLocalizations.of(context)!.continuer,
                      icon: Icons.arrow_forward_rounded,
                      onPressed: () => _goNext(pages.length),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        ),
      ),
      ),
    );
  }
}
