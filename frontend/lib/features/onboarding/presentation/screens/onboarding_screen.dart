import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/tutorial_storage_service.dart';
import '../../../../core/widgets/caredrive_button.dart';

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

  final _pages = const [
    OnboardingPageData(
      badgeText: 'VISION INTELLIGENTE IA',
      title: 'Évaluation Visuelle\nAssistée par IA',
      subtitle:
          'Évaluez avec précision votre acuité visuelle de loin et de près grâce à nos algorithmes d\'IA médicale spécialisée pour les conducteurs.',
      icon: Icons.remove_red_eye_rounded,
      gradientColors: [Color(0xFF082548), Color(0xFF1565C0)],
    ),
    OnboardingPageData(
      badgeText: '7 TESTS CERTIFIÉS',
      title: 'Protocole Médical\nPermis de Conduire',
      subtitle:
          'Réalisez les épreuves réglementaires : Acuité, Basse vision, Couleurs, Champ visuel et Éblouissement conforme aux exigences nationales.',
      icon: Icons.verified_user_rounded,
      gradientColors: [Color(0xFF1565C0), Color(0xFF2E86DE)],
    ),
    OnboardingPageData(
      badgeText: 'ACCOMPAGNEMENT VOCAL',
      title: 'Guidage Vocal &\nAnalyse Temps Réel',
      subtitle:
          'L\'IA analyse la position de votre visage, la distance et la stabilité de votre regard avec des consignes vocales claires.',
      icon: Icons.auto_awesome_rounded,
      gradientColors: [Color(0xFF082548), Color(0xFF2E9E35)],
    ),
    OnboardingPageData(
      badgeText: 'ATTESTATION QR CODE',
      title: 'Rapport Médical &\nCertificat Officiel',
      subtitle:
          'Obtenez instantanément votre certificat d\'aptitude visuelle sécurisé avec QR Code, prêt pour vos démarches de permis.',
      icon: Icons.workspace_premium_rounded,
      gradientColors: [Color(0xFF2E9E35), Color(0xFF56C271)],
    ),
  ];

  Future<void> _finishOnboarding() async {
    final storage = ref.read(tutorialStorageProvider);
    await storage.setTutorialCompleted(true);
    if (mounted) {
      context.go('/login');
    }
  }

  void _goNext() {
    if (_currentPage < _pages.length - 1) {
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
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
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
                      const Text(
                        'CareDrive IA',
                        style: TextStyle(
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
                    child: const Text(
                      'Passer',
                      style: TextStyle(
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
                itemCount: _pages.length,
                itemBuilder: (context, index) {
                  final item = _pages[index];
                  return Padding(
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
                      _pages.length,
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
                  CaredriveButton(
                    label: _currentPage == _pages.length - 1
                        ? 'Se Connecter / Démarrer'
                        : 'Continuer',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: _goNext,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
