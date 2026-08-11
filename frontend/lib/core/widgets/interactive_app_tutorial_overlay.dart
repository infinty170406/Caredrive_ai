import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import 'glass_card.dart';

class TutorialStepInfo {
  final String title;
  final String description;
  final IconData icon;
  final Alignment targetAlignment;
  final double targetHeightRatio;

  const TutorialStepInfo({
    required this.title,
    required this.description,
    required this.icon,
    required this.targetAlignment,
    required this.targetHeightRatio,
  });
}

class InteractiveAppTutorialOverlay extends StatefulWidget {
  final VoidCallback onFinish;

  const InteractiveAppTutorialOverlay({
    super.key,
    required this.onFinish,
  });

  @override
  State<InteractiveAppTutorialOverlay> createState() =>
      _InteractiveAppTutorialOverlayState();
}

class _InteractiveAppTutorialOverlayState
    extends State<InteractiveAppTutorialOverlay>
    with SingleTickerProviderStateMixin {
  int _currentStep = 0;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  final List<TutorialStepInfo> _steps = const [
    TutorialStepInfo(
      title: 'Assistant Médical IA',
      description:
          'C\'est votre centre de commande. Appuyez sur "Commencer un Examen Visuel" pour lancer l\'évaluation guidée par l\'intelligence artificielle.',
      icon: Icons.auto_awesome_rounded,
      targetAlignment: Alignment(0, -0.65),
      targetHeightRatio: 0.26,
    ),
    TutorialStepInfo(
      title: 'Statut d\'Aptitude Actuel',
      description:
          'Consultez instantanément votre résultat réglementaire : APTE, À ÉVALUER, ou INAPTE. Votre dernier examen validé s\'affiche ici.',
      icon: Icons.verified_user_rounded,
      targetAlignment: Alignment(0, -0.1),
      targetHeightRatio: 0.16,
    ),
    TutorialStepInfo(
      title: 'Mon Historique Médical',
      description:
          'Accédez à l\'historique complet de tous vos dépistages passés et à l\'évolution de vos scores d\'acuité au fil du temps.',
      icon: Icons.history_rounded,
      targetAlignment: Alignment(-0.5, 0.4),
      targetHeightRatio: 0.18,
    ),
    TutorialStepInfo(
      title: 'Certificat IA & QR Code',
      description:
          'Générez et téléchargez votre attestation médicale officielle avec QR Code pour le permis de conduire ou votre dossier.',
      icon: Icons.workspace_premium_rounded,
      targetAlignment: Alignment(0.5, 0.4),
      targetHeightRatio: 0.18,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep < _steps.length - 1) {
      setState(() => _currentStep++);
    } else {
      widget.onFinish();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = _steps[_currentStep];
    final media = MediaQuery.of(context).size;

    return Stack(
      children: [
        // Semi-transparent overlay backdrop
        GestureDetector(
          onTap: () {},
          child: Container(
            width: double.infinity,
            height: double.infinity,
            color: Colors.black.withValues(alpha: 0.72),
          ),
        ),

        // Glowing Animated Target Highlight Area
        Positioned(
          left: 16,
          right: 16,
          top: media.height * (0.5 + step.targetAlignment.y * 0.4) - (media.height * step.targetHeightRatio * 0.5),
          child: ScaleTransition(
            scale: _pulseAnimation,
            child: Container(
              height: media.height * step.targetHeightRatio,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.mainGreen, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.mainGreen.withValues(alpha: 0.5),
                    blurRadius: 20,
                    spreadRadius: 4,
                  ),
                ],
              ),
            ),
          ),
        ),

        // Floating Interactive Card
        Positioned(
          left: 20,
          right: 20,
          bottom: _currentStep < 2 ? 30 : null,
          top: _currentStep >= 2 ? 60 : null,
          child: Material(
            color: Colors.transparent,
            child: GlassCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Step Indicator Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.mainGreen.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'GUIDE INTERACTIF — ÉTAPE ${_currentStep + 1}/${_steps.length}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.mainGreen,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20, color: AppColors.textSecondary),
                        onPressed: widget.onFinish,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Step Icon & Title
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primaryNavy.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(step.icon, color: AppColors.primaryNavy, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          step.title,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textMain,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Description
                  Text(
                    step.description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Navigation Controls
                  Row(
                    children: [
                      if (_currentStep > 0) ...[
                        OutlinedButton(
                          onPressed: _previousStep,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            side: const BorderSide(color: AppColors.outline),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Précédent', style: TextStyle(fontSize: 13)),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _nextStep,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryNavy,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: Icon(
                            _currentStep == _steps.length - 1
                                ? Icons.check_circle_rounded
                                : Icons.arrow_forward_rounded,
                            size: 18,
                          ),
                          label: Text(
                            _currentStep == _steps.length - 1 ? 'Terminer le Guide' : 'Étape Suivante',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
