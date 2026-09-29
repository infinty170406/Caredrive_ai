import 'package:flutter/material.dart';

/// Croix de fixation centrale fine (non-grasse), de taille réduite et strictement fixe.
class GlareStimulus extends StatelessWidget {
  final double size;
  final Color primaryColor;
  final Color accentColor;
  final double strokeWidth;
  final Color? colorOverride;

  const GlareStimulus({
    super.key,
    this.size = 28.0,
    this.primaryColor = Colors.white,
    this.accentColor = Colors.redAccent,
    this.strokeWidth = 2,
    this.colorOverride,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveAccent = colorOverride ?? accentColor;
    final barThickness = strokeWidth.clamp(1.0, 2.0);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Croix de fixation fine - barre verticale avec ombre de contraste
          Container(
            width: barThickness,
            height: size * 0.75,
            decoration: BoxDecoration(
              color: effectiveAccent,
              borderRadius: BorderRadius.circular(1.0),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black87,
                  blurRadius: 1.5,
                  spreadRadius: 0.5,
                ),
              ],
            ),
          ),

          // Croix de fixation fine - barre horizontale avec ombre de contraste
          Container(
            width: size * 0.75,
            height: barThickness,
            decoration: BoxDecoration(
              color: effectiveAccent,
              borderRadius: BorderRadius.circular(1.0),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black87,
                  blurRadius: 1.5,
                  spreadRadius: 0.5,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
