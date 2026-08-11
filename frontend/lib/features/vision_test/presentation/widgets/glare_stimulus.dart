import 'package:flutter/material.dart';

/// Composant visuel indépendant représentant le stimulus central du test d'éblouissement.
/// Le stimulus est totalement découplé de la logique d'animation et des effets d'éblouissement.
class GlareStimulus extends StatelessWidget {
  final double size;
  final Color primaryColor;
  final Color accentColor;
  final double strokeWidth;

  const GlareStimulus({
    super.key,
    this.size = 36.0,
    this.primaryColor = Colors.white,
    this.accentColor = Colors.redAccent,
    this.strokeWidth = 2.5,
  });

  @override
  Widget build(BuildContext context) {
    final barThickness = (size * 0.16).clamp(3.0, 8.0);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Barre verticale de la petite croix rouge
          Container(
            width: barThickness,
            height: size,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(1.5),
            ),
          ),
          // Barre horizontale de la petite croix rouge
          Container(
            width: size,
            height: barThickness,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(1.5),
            ),
          ),
        ],
      ),
    );
  }
}
