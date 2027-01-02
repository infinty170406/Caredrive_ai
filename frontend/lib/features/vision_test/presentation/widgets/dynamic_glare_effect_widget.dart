import 'dart:math';
import 'package:flutter/material.dart';
import 'glare_stimulus.dart';

/// Configuration du moteur de séquence d'éblouissement.
class GlareAnimationConfig {
  final Duration cycleDuration;
  final double flashFrequencyHz;
  final double maxRgbOffset;
  final double maxGlowRadius;
  final double maxFlashIntensity;
  final double maxGhostOffset;

  const GlareAnimationConfig({
    this.cycleDuration = const Duration(milliseconds: 50),
    this.flashFrequencyHz = 1.8,
    this.maxRgbOffset = 26.0,
    this.maxGlowRadius = 48.0,
    this.maxFlashIntensity = 1.0,
    this.maxGhostOffset = 32.0,
  });
}

/// Modèle pour les micro-particules lumineuses gris-blanc discrètes du halo
class GlareParticle {
  final double xRatio; // -1.0 à 1.0 depuis le centre
  final double yRatio;
  final double radius;
  final double baseOpacity;
  final Color color;
  final double driftSpeed;
  final double driftAngle;

  const GlareParticle({
    required this.xRatio,
    required this.yRatio,
    required this.radius,
    required this.baseOpacity,
    required this.color,
    required this.driftSpeed,
    required this.driftAngle,
  });
}

/// Widget d'effet d'éblouissement clinique photoréaliste en 8 phases.
/// Reproduit les caractéristiques lumineuses d'une source lumineuse directe :
/// - Cœur blanc pur fortement surexposé
/// - Blanc diffus et très intense débordant largement
/// - Contours lumineux flous et irréguliers
/// - Micro-particules gris-blanc discrètes dans le halo
/// - Pulsation organique douce (aucun clignotement stroboscopique)
/// - Extinction progressive et persistance rétinienne résiduelle (afterglow)
/// - Cible de fixation centrale fixe
class DynamicGlareEffectWidget extends StatefulWidget {
  final Widget? customStimulus;
  final double stimulusSize;
  final bool isExposing;
  final Duration exposureDuration;
  final GlareAnimationConfig config;
  final VoidCallback? onExposureCompleted;
  final VoidCallback? onCycleCompleted;

  const DynamicGlareEffectWidget({
    super.key,
    this.customStimulus,
    this.stimulusSize = 36.0,
    this.isExposing = true,
    this.exposureDuration = const Duration(seconds: 7),
    this.config = const GlareAnimationConfig(),
    this.onExposureCompleted,
    this.onCycleCompleted,
  });

  @override
  State<DynamicGlareEffectWidget> createState() => DynamicGlareEffectWidgetState();
}

class DynamicGlareEffectWidgetState extends State<DynamicGlareEffectWidget>
    with TickerProviderStateMixin {
  late AnimationController _exposureController;
  late AnimationController _pulseController;
  late List<GlareParticle> _particles;
  bool _hasTriggeredCompletion = false;

  @override
  void initState() {
    super.initState();

    // Génération pré-calculée des micro-particules gris-blanc discrètes (sans allocation dans build/paint)
    _particles = _generateParticles(28);

    // Contrôleur principal guidant les 8 phases d'exposition clinique
    _exposureController = AnimationController(
      vsync: this,
      duration: widget.exposureDuration,
    );

    final pulseDurationMs = widget.config.flashFrequencyHz > 0
        ? (1000.0 / widget.config.flashFrequencyHz.clamp(0.5, 4.0)).round()
        : 1200;

    // Contrôleur de pulsation organique douce (~1.0 à 2.0 Hz, onde sinusoïdale naturelle)
    _pulseController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: pulseDurationMs),
    );

    _exposureController.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_hasTriggeredCompletion) {
        _hasTriggeredCompletion = true;
        widget.onExposureCompleted?.call();
      }
    });

    if (widget.isExposing) {
      _startSequence();
    }
  }

  void _startSequence() {
    if (_exposureController.isAnimating) return;
    _hasTriggeredCompletion = false;
    _exposureController.forward(from: 0.0);
    _pulseController.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(DynamicGlareEffectWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isExposing && !_exposureController.isAnimating && !_hasTriggeredCompletion) {
      _startSequence();
    } else if (!widget.isExposing && _exposureController.isAnimating) {
      stopEffect();
    }
  }

  @override
  void dispose() {
    _exposureController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  /// Arrêt immédiat sécurisé de l'effet d'éblouissement
  void stopEffect() {
    _exposureController.stop();
    _pulseController.stop();
  }

  List<GlareParticle> _generateParticles(int count) {
    final rng = Random(42); // Seed déterministe pour stabilité visuelle
    final list = <GlareParticle>[];
    for (int i = 0; i < count; i++) {
      final angle = rng.nextDouble() * 2 * pi;
      final dist = 0.2 + 0.75 * sqrt(rng.nextDouble()); // Répartition radiale
      final greyLevel = 210 + rng.nextInt(45); // Teintes gris clair à blanc
      list.add(
        GlareParticle(
          xRatio: cos(angle) * dist,
          yRatio: sin(angle) * dist,
          radius: 1.2 + rng.nextDouble() * 2.8,
          baseOpacity: 0.15 + rng.nextDouble() * 0.35,
          color: Color.fromRGBO(greyLevel, greyLevel, greyLevel, 1.0),
          driftSpeed: 0.4 + rng.nextDouble() * 0.8,
          driftAngle: rng.nextDouble() * 2 * pi,
        ),
      );
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isExposing) {
      return const SizedBox.shrink();
    }

    final stimulusWidget = widget.customStimulus ??
        GlareStimulus(
          size: widget.stimulusSize,
          accentColor: Colors.redAccent,
          strokeWidth: 2.0,
        );

    return AnimatedBuilder(
      animation: Listenable.merge([_exposureController, _pulseController]),
      builder: (context, child) {
        final progress = _exposureController.value;
        final pulse = _pulseController.value;

        return Stack(
          alignment: Alignment.center,
          children: [
            // Fond d'éblouissement fluide plein écran à 60 FPS
            Positioned.fill(
              child: CustomPaint(
                painter: _PhotorealisticGlarePainter(
                  progress: progress,
                  pulse: pulse,
                  particles: _particles,
                ),
              ),
            ),

            // Croix de fixation centrale, strictement immobile au centre de la mire
            // Visible pendant toute l'exposition avec contraste garanti
            IgnorePointer(
              child: Center(
                child: stimulusWidget,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Peintre personnalisé haute performance (60 FPS) pour le rendu lumineux réaliste
class _PhotorealisticGlarePainter extends CustomPainter {
  final double progress; // 0.0 -> 1.0 (les 8 phases)
  final double pulse; // 0.0 -> 1.0 (respiration organique douce)
  final List<GlareParticle> particles;

  _PhotorealisticGlarePainter({
    required this.progress,
    required this.pulse,
    required this.particles,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final minDimension = min(size.width, size.height);

    // -------------------------------------------------------------------------
    // CALCUL DES 8 PHASES DU DÉROULEMENT CLINIQUE
    // -------------------------------------------------------------------------
    // Phase 1 (0.00 à 0.14) : Montée progressive de la source lumineuse
    // Phase 2 (0.14 à 0.28) : Apparition du noyau blanc lumineux
    // Phase 3 (0.28 à 0.42) : Expansion du halo lumineux radial
    // Phase 4 & 5 (0.42 à 0.78) : Pulsation lumineuse organique & maintien contrôlé
    // Phase 6 (0.78 à 0.90) : Extinction progressive de la source
    // Phase 7 (0.90 à 1.00) : Persistance visuelle résiduelle (afterglow rétinien)
    // -------------------------------------------------------------------------

    double coreAlpha = 0.0;
    double coreRadiusRatio = 0.0;
    double haloExpansionRatio = 0.0;
    double haloAlpha = 0.0;
    double afterimageAlpha = 0.0;

    if (progress < 0.14) {
      // Phase 1 : Montée progressive
      final t = progress / 0.14;
      coreAlpha = 0.3 * t;
      coreRadiusRatio = 0.20 * t;
      haloExpansionRatio = 0.30 * t;
      haloAlpha = 0.3 * t;
    } else if (progress < 0.28) {
      // Phase 2 : Apparition du noyau lumineux
      final t = (progress - 0.14) / 0.14;
      coreAlpha = 0.3 + (0.7 * t);
      coreRadiusRatio = 0.20 + (0.30 * t);
      haloExpansionRatio = 0.30 + (0.30 * t);
      haloAlpha = 0.3 + (0.5 * t);
    } else if (progress < 0.42) {
      // Phase 3 : Déploiement du halo radial
      final t = (progress - 0.28) / 0.14;
      coreAlpha = 1.0;
      coreRadiusRatio = 0.50 + (0.50 * t);
      haloExpansionRatio = 0.60 + (0.40 * t);
      haloAlpha = 0.8 + (0.2 * t);
    } else if (progress < 0.78) {
      // Phase 4 & 5 : Pulsation organique douce et maintien de l'exposition
      final organicPulse = sin(pulse * pi); // 0 -> 1 -> 0 fluide
      coreAlpha = 1.0;
      coreRadiusRatio = 0.95 + (0.05 * organicPulse);
      haloExpansionRatio = 0.95 + (0.05 * organicPulse);
      haloAlpha = 0.96 + (0.04 * organicPulse);
    } else if (progress < 0.90) {
      // Phase 6 : Extinction progressive
      final t = (progress - 0.78) / 0.12;
      final decay = 1.0 - t;
      coreAlpha = decay;
      coreRadiusRatio = decay;
      haloExpansionRatio = decay;
      haloAlpha = decay;
      afterimageAlpha = 0.6 * sin(t * pi);
    } else {
      // Phase 7 : Persistance visuelle résiduelle (afterglow rétinien)
      final t = (progress - 0.90) / 0.10;
      final fade = 1.0 - t;
      coreAlpha = 0.0;
      haloAlpha = 0.0;
      afterimageAlpha = 0.45 * fade;
    }

    final organicPulse = sin(pulse * pi);

    // 1. Halo extérieur diffus doux (dégradé radial transparent aux bordures pour préserver l'environnement sombre)
    if (haloAlpha > 0.01) {
      final outerHaloRadius = minDimension * 0.55 * haloExpansionRatio * (1.0 + 0.03 * organicPulse);
      final outerGradient = RadialGradient(
        center: Alignment.center,
        radius: 1.0,
        colors: [
          Colors.white.withValues(alpha: 0.65 * haloAlpha),
          const Color(0xFFF1F5F9).withValues(alpha: 0.40 * haloAlpha),
          const Color(0xFFE2E8F0).withValues(alpha: 0.18 * haloAlpha),
          const Color(0xFF94A3B8).withValues(alpha: 0.05 * haloAlpha),
          Colors.transparent,
        ],
        stops: const [0.0, 0.35, 0.65, 0.85, 1.0],
      );

      final outerPaint = Paint()
        ..shader = outerGradient.createShader(
          Rect.fromCircle(center: center, radius: outerHaloRadius),
        );
      canvas.drawCircle(center, outerHaloRadius, outerPaint);

      // Débordement lumineux asymétrique / irrégulier subtil
      final irregularRadius = outerHaloRadius * 0.80;
      final irregularOffset = Offset(center.dx + (sin(pulse * pi * 2) * 6.0), center.dy - 4.0);
      final irregularGradient = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.45 * haloAlpha),
          const Color(0xFFF1F5F9).withValues(alpha: 0.20 * haloAlpha),
          Colors.transparent,
        ],
        stops: const [0.0, 0.50, 1.0],
      );
      final irregularPaint = Paint()
        ..shader = irregularGradient.createShader(
          Rect.fromCircle(center: irregularOffset, radius: irregularRadius),
        );
      canvas.drawCircle(irregularOffset, irregularRadius, irregularPaint);
    }

    // 2. Halo intermédiaire concentré (corolle lumineuse intense)
    if (haloAlpha > 0.01) {
      final midGlowRadius = minDimension * 0.32 * haloExpansionRatio * (1.0 + 0.05 * organicPulse);
      final midGradient = RadialGradient(
        center: Alignment.center,
        radius: 1.0,
        colors: [
          Colors.white.withValues(alpha: 0.90 * haloAlpha),
          const Color(0xFFFAFBFD).withValues(alpha: 0.70 * haloAlpha),
          const Color(0xFFE2E8F0).withValues(alpha: 0.25 * haloAlpha),
          Colors.transparent,
        ],
        stops: const [0.0, 0.40, 0.75, 1.0],
      );
      final midPaint = Paint()
        ..shader = midGradient.createShader(
          Rect.fromCircle(center: center, radius: midGlowRadius),
        );
      canvas.drawCircle(center, midGlowRadius, midPaint);
    }

    // 3. Rayons optiques subtils d'éblouissement (diffraction 8 axes)
    if (coreAlpha > 0.15) {
      final rayPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.22 * coreAlpha * (0.85 + 0.15 * organicPulse))
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke;
      final rayLength = minDimension * 0.38 * coreRadiusRatio;
      for (int i = 0; i < 8; i++) {
        final angle = (i * pi / 4) + (pulse * 0.04);
        final cosA = cos(angle);
        final sinA = sin(angle);
        canvas.drawLine(
          Offset(center.dx + cosA * (minDimension * 0.07), center.dy + sinA * (minDimension * 0.07)),
          Offset(center.dx + cosA * rayLength, center.dy + sinA * rayLength),
          rayPaint,
        );
      }
    }

    // 4. Micro-particules gris-blanc discrètes flottant dans le halo
    if (haloAlpha > 0.15) {
      final particleFieldRadius = minDimension * 0.35 * haloExpansionRatio;
      for (final p in particles) {
        final driftX = cos(p.driftAngle) * (pulse * 5.0 * p.driftSpeed);
        final driftY = sin(p.driftAngle) * (pulse * 5.0 * p.driftSpeed);
        final px = center.dx + (p.xRatio * particleFieldRadius) + driftX;
        final py = center.dy + (p.yRatio * particleFieldRadius) + driftY;

        final particlePaint = Paint()
          ..color = p.color.withValues(alpha: (p.baseOpacity * haloAlpha).clamp(0.0, 1.0))
          ..style = PaintingStyle.fill;

        canvas.drawCircle(Offset(px, py), p.radius, particlePaint);
      }
    }

    // 5. Cœur blanc pur intense et lumineux (source centrale concentrée)
    if (coreAlpha > 0.01) {
      final coreRadius = minDimension * 0.18 * coreRadiusRatio * (1.0 + 0.04 * organicPulse);
      final coreGradient = RadialGradient(
        colors: [
          Colors.white,
          Colors.white.withValues(alpha: 0.98 * coreAlpha),
          const Color(0xFFFFFBEB).withValues(alpha: 0.80 * coreAlpha),
          const Color(0xFFFEF3C7).withValues(alpha: 0.30 * coreAlpha),
          Colors.transparent,
        ],
        stops: const [0.0, 0.35, 0.65, 0.85, 1.0],
      );

      final corePaint = Paint()
        ..shader = coreGradient.createShader(
          Rect.fromCircle(center: center, radius: coreRadius),
        );
      canvas.drawCircle(center, coreRadius, corePaint);

      // Cœur saturé blanc pur
      final saturatedCoreRadius = coreRadius * 0.40;
      final satPaint = Paint()..color = Colors.white.withValues(alpha: (0.95 * coreAlpha).clamp(0.0, 1.0));
      canvas.drawCircle(center, saturatedCoreRadius, satPaint);
    }

    // 6. Phase 7 : Persistance visuelle résiduelle (afterglow rétinien rémanent)
    if (afterimageAlpha > 0.01) {
      final afterglowRadius = minDimension * 0.28;
      final afterglowGradient = RadialGradient(
        colors: [
          const Color(0xFFF4F6FA).withValues(alpha: 0.40 * afterimageAlpha),
          const Color(0xFFE8EDF4).withValues(alpha: 0.20 * afterimageAlpha),
          Colors.transparent,
        ],
        stops: const [0.0, 0.60, 1.0],
      );
      final afterglowPaint = Paint()
        ..shader = afterglowGradient.createShader(
          Rect.fromCircle(center: center, radius: afterglowRadius),
        );
      canvas.drawCircle(center, afterglowRadius, afterglowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PhotorealisticGlarePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.pulse != pulse;
  }
}
