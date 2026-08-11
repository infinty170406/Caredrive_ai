import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/test_entities.dart';

/// Widget visualisant la grille de sensibilité du champ visuel sous forme de carte thermique clinique.
class VisualFieldHeatmapWidget extends StatelessWidget {
  final VisualFieldResult result;
  final double size;

  const VisualFieldHeatmapWidget({
    super.key,
    required this.result,
    this.size = 280,
  });

  @override
  Widget build(BuildContext context) {
    final points = result.gridPoints;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFF0A0C0E),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
          ),
          child: Stack(
            children: [
              // Grille de quadrants repères
              Positioned.fill(
                child: CustomPaint(
                  painter: _GridCrossPainter(),
                ),
              ),

              // Points de stimuli cartographiés sur la grille
              for (final pt in points.where((p) => !p.isFalsePositiveCheck))
                Positioned(
                  left: (size / 2) + (pt.x * (size / 2) * 0.85) - 8,
                  top: (size / 2) + (pt.y * (size / 2) * 0.85) - 8,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: pt.wasSeen
                          ? (pt.isFalseNegativeCheck
                              ? AppColors.tertiary
                              : AppColors.secondary.withValues(alpha: 0.85))
                          : AppColors.error.withValues(alpha: 0.85),
                      boxShadow: [
                        BoxShadow(
                          color: pt.wasSeen
                              ? AppColors.secondary.withValues(alpha: 0.4)
                              : AppColors.error.withValues(alpha: 0.4),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                ),

              // Indication centrale du point d'ancrage
              Center(
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
              ),

              // Labels des quadrants
              _buildQuadrantLabel('HG', Alignment.topLeft),
              _buildQuadrantLabel('HD', Alignment.topRight),
              _buildQuadrantLabel('BG', Alignment.bottomLeft),
              _buildQuadrantLabel('BD', Alignment.bottomRight),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Légende explicative
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _legendItem(AppColors.secondary, 'Vu'),
            const SizedBox(width: 16),
            _legendItem(AppColors.error, 'Non vu'),
            const SizedBox(width: 16),
            _legendItem(AppColors.tertiary, 'Faux -'),
          ],
        ),
      ],
    );
  }

  Widget _buildQuadrantLabel(String text, Alignment alignment) {
    return Align(
      alignment: alignment,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Text(
          text,
          style: TextStyle(
            color: AppColors.outlineVariant.withValues(alpha: 0.5),
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(color: AppColors.outlineVariant, fontSize: 11),
        ),
      ],
    );
  }
}

class _GridCrossPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.outlineVariant.withValues(alpha: 0.15)
      ..strokeWidth = 1;

    canvas.drawLine(
      Offset(size.width / 2, 0),
      Offset(size.width / 2, size.height),
      paint,
    );

    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
