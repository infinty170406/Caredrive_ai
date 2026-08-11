import 'dart:ui';
import 'package:flutter/material.dart';
import 'glare_stimulus.dart';

/// Configuration du moteur de séquence d'éblouissement.
class GlareAnimationConfig {
  final Duration cycleDuration;
  final double maxRgbOffset;
  final double maxGlowRadius;
  final double maxFlashIntensity;
  final double maxGhostOffset;

  const GlareAnimationConfig({
    this.cycleDuration = const Duration(milliseconds: 120),
    this.maxRgbOffset = 26.0,
    this.maxGlowRadius = 48.0,
    this.maxFlashIntensity = 0.95,
    this.maxGhostOffset = 32.0,
  });
}

/// Widget d'effet d'éblouissement dynamique unifié (Dynamic Glare Renderer).
/// Applique toutes les transformations visuelles (Inversion matricielle, RGB Split,
/// Bloom du stimulus, Ghosting du stimulus et Strobe Flash) sur TOUTE la page / scène.
class DynamicGlareEffectWidget extends StatefulWidget {
  final Widget? customStimulus;
  final double stimulusSize;
  final bool isExposing;
  final GlareAnimationConfig config;
  final VoidCallback? onCycleCompleted;

  const DynamicGlareEffectWidget({
    super.key,
    this.customStimulus,
    this.stimulusSize = 36.0,
    this.isExposing = true,
    this.config = const GlareAnimationConfig(),
    this.onCycleCompleted,
  });

  @override
  State<DynamicGlareEffectWidget> createState() => DynamicGlareEffectWidgetState();
}

class DynamicGlareEffectWidgetState extends State<DynamicGlareEffectWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _sequenceController;

  /// Matrice d'inversion réelle des couleurs des pixels (255 - R, 255 - G, 255 - B)
  static const ColorFilter matrixInversionFilter = ColorFilter.matrix([
    -1.0,  0.0,  0.0, 0.0, 255.0,
     0.0, -1.0,  0.0, 0.0, 255.0,
     0.0,  0.0, -1.0, 0.0, 255.0,
     0.0,  0.0,  0.0, 1.0,   0.0,
  ]);

  @override
  void initState() {
    super.initState();
    _sequenceController = AnimationController(
      vsync: this,
      duration: widget.config.cycleDuration,
    );

    if (widget.isExposing) {
      _sequenceController.repeat();
    }
  }

  @override
  void didUpdateWidget(DynamicGlareEffectWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isExposing && !_sequenceController.isAnimating) {
      _sequenceController.repeat();
    } else if (!widget.isExposing && _sequenceController.isAnimating) {
      _sequenceController.stop();
      _sequenceController.reset();
    }
  }

  @override
  void dispose() {
    _sequenceController.dispose();
    super.dispose();
  }

  /// Interruption et arrêt immédiat des animations d'éblouissement
  void stopEffect() {
    _sequenceController.stop();
    _sequenceController.reset();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isExposing) {
      return const SizedBox.shrink();
    }

    final stimulusWidget = widget.customStimulus ?? GlareStimulus(size: widget.stimulusSize);

    return AnimatedBuilder(
      animation: _sequenceController,
      builder: (context, child) {
        final t = _sequenceController.value; // Timeline ultra-rapide 0.0 -> 1.0 (200ms)

        bool isInverted = false;
        double flashOpacity = 0.0;
        double rgbOffset = 0.0;
        double glowIntensity = 0.0;
        double glowRadius = 0.0;
        double ghostOpacity = 0.0;
        double ghostOffset = 0.0;
        double scaleJitter = 1.0;

        // Glow & Bloom ramp up / down (0.05 à 0.45)
        if (t >= 0.05 && t < 0.45) {
          final p = (t - 0.05) / 0.40;
          glowIntensity = (1.0 - (p - 0.5).abs() * 2.0).clamp(0.0, 1.0);
          glowRadius = widget.config.maxGlowRadius * glowIntensity;
        }

        // Flash blanc stroboscopique (0.25 à 0.45)
        if (t >= 0.25 && t < 0.45) {
          final p = (t - 0.25) / 0.20;
          flashOpacity = (1.0 - (p - 0.5).abs() * 2.0).clamp(0.0, 1.0) * widget.config.maxFlashIntensity;
        }

        // Inversion Noir / Blanc (0.45 à 0.65)
        if (t >= 0.45 && t < 0.65) {
          isInverted = true;
          scaleJitter = 1.08;
        }

        // RGB Split / Aberration chromatique (0.55 à 0.85)
        if (t >= 0.55 && t < 0.85) {
          final p = (t - 0.55) / 0.30;
          rgbOffset = (1.0 - (p - 0.5).abs() * 2.0) * widget.config.maxRgbOffset;
        }

        // Ghosting / Motion trail (0.70 à 0.98)
        if (t >= 0.70 && t < 0.98) {
          final p = (t - 0.70) / 0.28;
          ghostOpacity = (1.0 - p).clamp(0.0, 1.0);
          ghostOffset = widget.config.maxGhostOffset * (1.0 - p);
        }

        final backgroundColor = isInverted ? Colors.white : Colors.black;

        return Container(
          width: double.infinity,
          height: double.infinity,
          color: backgroundColor,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // ---------------------------------------------------
              // 1. HALO / BLOOM LUMINEUX PLEIN ÉCRAN ANIMÉ ET DYNAMIQUE
              // ---------------------------------------------------
              if (glowIntensity > 0.01 && glowRadius > 0.5) ...[
                Positioned.fill(
                  child: Center(
                    child: Container(
                      width: widget.stimulusSize * 8 + glowRadius * 7,
                      height: widget.stimulusSize * 8 + glowRadius * 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            isInverted
                                ? Colors.black.withValues(alpha: 0.85 * glowIntensity)
                                : Colors.white.withValues(alpha: 0.95 * glowIntensity),
                            isInverted
                                ? Colors.black.withValues(alpha: 0.35 * glowIntensity)
                                : Colors.white.withValues(alpha: 0.45 * glowIntensity),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],

              // ---------------------------------------------------
              // 2. ABERRATION CHROMATIQUE / RGB SPLIT SUR LA PAGE
              // ---------------------------------------------------
              if (rgbOffset > 0.1) ...[
                // BANDE CANAL ROUGE DYNAMIQUE (Offset négatif X sur la page)
                Positioned.fill(
                  child: Transform.translate(
                    offset: Offset(-rgbOffset * 3.0, 0),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.redAccent.withValues(alpha: 0.28),
                            Colors.transparent,
                            Colors.redAccent.withValues(alpha: 0.18),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // BANDE CANAL CYAN DYNAMIQUE (Offset positif X sur la page)
                Positioned.fill(
                  child: Transform.translate(
                    offset: Offset(rgbOffset * 3.0, 0),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.cyanAccent.withValues(alpha: 0.28),
                            Colors.transparent,
                            Colors.cyanAccent.withValues(alpha: 0.18),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // DECALAGE RGB AUTOUR DE LA PAGE (HALO ROUGE ET CYAN DÉCALÉS)
                Transform.translate(
                  offset: Offset(-rgbOffset * 1.8, 0),
                  child: Container(
                    width: widget.stimulusSize * 5,
                    height: widget.stimulusSize * 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.redAccent.withValues(alpha: 0.3),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: Offset(rgbOffset * 1.8, 0),
                  child: Container(
                    width: widget.stimulusSize * 5,
                    height: widget.stimulusSize * 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.cyanAccent.withValues(alpha: 0.3),
                    ),
                  ),
                ),
              ],

              // ---------------------------------------------------
              // 3. GHOSTING / MOTION TRAIL DU HALO SUR LA PAGE
              // ---------------------------------------------------
              if (ghostOpacity > 0.01) ...[
                Transform.translate(
                  offset: Offset(-ghostOffset * 2.0, -ghostOffset * 0.5),
                  child: Opacity(
                    opacity: (ghostOpacity * 0.25).clamp(0.0, 1.0),
                    child: Container(
                      width: widget.stimulusSize * 6,
                      height: widget.stimulusSize * 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: (isInverted ? Colors.black : Colors.white).withValues(alpha: 0.3),
                      ),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: Offset(-ghostOffset * 1.0, -ghostOffset * 0.2),
                  child: Opacity(
                    opacity: (ghostOpacity * 0.45).clamp(0.0, 1.0),
                    child: Container(
                      width: widget.stimulusSize * 5.5,
                      height: widget.stimulusSize * 5.5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: (isInverted ? Colors.black : Colors.white).withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                ),
              ],

              // ---------------------------------------------------
              // 4. PETITE CROIX ROUGE CENTRALE PARFAITEMENT IMMOBILE
              // ---------------------------------------------------
              // La croix rouge centrale reste 100% immobile au centre
              stimulusWidget,

              // ---------------------------------------------------
              // 5. STROBE FLASH BLANC PLEIN ÉCRAN SUR TOUTE LA PAGE
              // ---------------------------------------------------
              if (flashOpacity > 0.01)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      color: Colors.white.withValues(alpha: flashOpacity),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
