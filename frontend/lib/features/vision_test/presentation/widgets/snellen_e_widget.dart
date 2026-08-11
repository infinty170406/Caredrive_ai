import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/clinical_test_models.dart';

/// Widget vectoriel personnalisable affichant l'optotype "E de Snellen"
/// conforme aux normes d'ophtalmologie (rapport 5:5 avec 5 barres/espaces égaux).
class SnellenEWidget extends StatelessWidget {
  final double size;
  final SnellenEOrientation orientation;
  final Color color;
  final bool showFeedbackBorder;
  final bool? isCorrectFeedback;

  const SnellenEWidget({
    super.key,
    required this.size,
    required this.orientation,
    this.color = AppColors.onSurface,
    this.showFeedbackBorder = false,
    this.isCorrectFeedback,
  });

  @override
  Widget build(BuildContext context) {
    final angleRad = orientation.degrees * (math.pi / 180.0);

    return Container(
      width: size + (showFeedbackBorder ? 24 : 0),
      height: size + (showFeedbackBorder ? 24 : 0),
      padding: showFeedbackBorder ? const EdgeInsets.all(12) : EdgeInsets.zero,
      decoration: showFeedbackBorder
          ? BoxDecoration(
              color: isCorrectFeedback == true
                  ? AppColors.secondary.withValues(alpha: 0.15)
                  : (isCorrectFeedback == false
                      ? AppColors.error.withValues(alpha: 0.15)
                      : Colors.transparent),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isCorrectFeedback == true
                    ? AppColors.secondary
                    : (isCorrectFeedback == false
                        ? AppColors.error
                        : AppColors.outlineVariant),
                width: 2,
              ),
            )
          : null,
      child: Transform.rotate(
        angle: angleRad,
        child: CustomPaint(
          size: Size(size, size),
          painter: _SnellenEPainter(color: color),
        ),
      ),
    );
  }
}

/// Peintre géométrique de haute précision pour dessiner le E de Snellen
/// (Grille 5x5 d'optotype standard).
class _SnellenEPainter extends CustomPainter {
  final Color color;

  _SnellenEPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final unit = size.width / 5.0; // Chaque barre et espace vaut 1/5 de la taille

    // 1. Barre verticale gauche (colonne 0, lignes 0 à 4)
    canvas.drawRect(Rect.fromLTWH(0, 0, unit, size.height), paint);

    // 2. Barre horizontale supérieure (ligne 0, colonnes 1 à 4)
    canvas.drawRect(Rect.fromLTWH(unit, 0, unit * 4, unit), paint);

    // 3. Barre horizontale médiane (ligne 2, colonnes 1 à 4)
    canvas.drawRect(Rect.fromLTWH(unit, unit * 2, unit * 4, unit), paint);

    // 4. Barre horizontale inférieure (ligne 4, colonnes 1 à 4)
    canvas.drawRect(Rect.fromLTWH(unit, unit * 4, unit * 4, unit), paint);
  }

  @override
  bool shouldRepaint(covariant _SnellenEPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
