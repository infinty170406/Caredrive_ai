import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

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

class GuidedTourOverlay extends StatefulWidget {
  final List<TutorialStepInfo> steps;
  final String stageLabel; // e.g. "DASHBOARD", "CONSENTEMENT"
  final String? nextPageButtonLabel; // e.g. "→ Page Suivante"
  final VoidCallback? onNextPage;
  final VoidCallback onClose;

  const GuidedTourOverlay({
    super.key,
    required this.steps,
    required this.stageLabel,
    this.nextPageButtonLabel,
    this.onNextPage,
    required this.onClose,
  });

  @override
  State<GuidedTourOverlay> createState() => _GuidedTourOverlayState();
}

class _GuidedTourOverlayState extends State<GuidedTourOverlay>
    with SingleTickerProviderStateMixin {
  int _currentStep = 0;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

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

  void _handleNextStep() {
    if (_currentStep < widget.steps.length - 1) {
      setState(() => _currentStep++);
    } else {
      if (widget.onNextPage != null) {
        widget.onNextPage!();
      } else {
        widget.onClose();
      }
    }
  }

  void _handlePreviousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.steps.isEmpty) return const SizedBox.shrink();

    final step = widget.steps[_currentStep];
    final media = MediaQuery.of(context).size;
    final mediaPadding = MediaQuery.of(context).padding;
    final isLastStep = _currentStep == widget.steps.length - 1;

    final targetTop = media.height * (0.5 + step.targetAlignment.y * 0.4) - (media.height * step.targetHeightRatio * 0.5);
    final placeCardAtTop = step.targetAlignment.y > 0.1 || targetTop > (media.height * 0.45);

    return Stack(
      children: [
        // Dark backdrop
        GestureDetector(
          onTap: () {},
          child: Container(
            width: double.infinity,
            height: double.infinity,
            color: Colors.black.withValues(alpha: 0.65),
          ),
        ),

        // Green Glowing Highlight Box over targeted element
        Positioned(
          left: 16,
          right: 16,
          top: targetTop,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: ScaleTransition(
                scale: _pulseAnimation,
                child: Container(
                  width: double.infinity,
                  height: media.height * step.targetHeightRatio,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.mainGreen, width: 3.0),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.mainGreen.withValues(alpha: 0.6),
                        blurRadius: 22,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        // Modal Card Positioned Dynamically Top or Bottom (Never covers target zone!)
        AnimatedPositioned(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          left: 16,
          right: 16,
          top: placeCardAtTop ? mediaPadding.top + 16 : null,
          bottom: placeCardAtTop ? null : 24,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Material(
                color: Colors.transparent,
                child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Header: Green Pill Badge + Close Button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.mainGreen.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          AppLocalizations.of(context)!.guideInteractifEtapeFormat(_currentStep + 1, widget.steps.length),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.mainGreen,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 22, color: AppColors.textSecondary),
                        onPressed: widget.onClose,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Title & Icon Row
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primaryNavy.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(step.icon, color: AppColors.primaryNavy, size: 26),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          step.title,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryNavy,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Step Description
                  Text(
                    step.description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Action Button
                  Row(
                    children: [
                      if (_currentStep > 0) ...[
                        OutlinedButton(
                          onPressed: _handlePreviousStep,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            side: const BorderSide(color: AppColors.outline),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: const Icon(Icons.arrow_back_rounded, size: 18, color: AppColors.primaryNavy),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _handleNextStep,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryNavy,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 0,
                          ),
                          icon: Icon(
                            isLastStep ? Icons.arrow_forward_rounded : Icons.arrow_forward_rounded,
                            size: 18,
                          ),
                          label: Text(
                            isLastStep
                                ? (widget.nextPageButtonLabel ?? '→ Page Suivante')
                                : AppLocalizations.of(context)!.etapeSuivanteButton,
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
          ),
        ),
      ],
    );
  }
}
