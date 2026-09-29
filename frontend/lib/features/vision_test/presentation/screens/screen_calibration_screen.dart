import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../providers/screening_context_provider.dart';
class ScreenCalibrationScreen extends ConsumerStatefulWidget {
  const ScreenCalibrationScreen({super.key});

  @override
  ConsumerState<ScreenCalibrationScreen> createState() => _ScreenCalibrationScreenState();
}

class _ScreenCalibrationScreenState extends ConsumerState<ScreenCalibrationScreen> {
  // Target physical size: 50 mm (5 cm)
  static const double targetMm = 50.0;
  
  // Adjusted width in logical pixels
  double _virtualRuleWidthPx = 180.0;

  @override
  Widget build(BuildContext context) {
    final screeningContext = ref.watch(screeningContextProvider);
    // Calculated PPI = (width in px / (targetMm / 25.4))
    final calculatedPpi = (_virtualRuleWidthPx / (targetMm / 25.4));

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.etalonnageResolutionEcranPpi),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Instructions Card
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              color: Colors.blue.shade50,
              child: const Padding(
                padding: EdgeInsets.all(18.0),
                child: Row(
                  children: [
                    Icon(Icons.straighten_rounded, size: 36, color: AppColors.primaryBlue),
                    SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        'Plaquez un ruban à mesurer ou une règle physique sur l\'écran. '
                        'Ajustez les boutons + et - pour que la ligne bleue ci-dessous mesure exactement 5 cm (50 mm).',
                        style: TextStyle(fontSize: 14, height: 1.4, color: AppColors.textDark),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Virtual Ruler Display Area
            Center(
              child: Column(
                children: [
                  const Text(
                    'Règle Virtuelle d\'Étalonnage (Cible : 5 cm)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),

                  // Interactive Ruler Widget
                  Container(
                    width: _virtualRuleWidthPx,
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withValues(alpha: 0.15),
                      border: Border.all(color: AppColors.primaryBlue, width: 3),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Stack(
                      children: [
                        // Ruler Ticks
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _RulerPainter(),
                          ),
                        ),
                        Center(
                          child: Text(AppLocalizations.of(context)!.t_50Cm,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Controls (+ / - buttons)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton.filledTonal(
                        iconSize: 32,
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () {
                          if (_virtualRuleWidthPx > 80) {
                            setState(() => _virtualRuleWidthPx -= 2.0);
                          }
                        },
                      ),
                      const SizedBox(width: 16),
                      Text(
                        '${_virtualRuleWidthPx.toStringAsFixed(1)} px',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 16),
                      IconButton.filledTonal(
                        iconSize: 32,
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () {
                          if (_virtualRuleWidthPx < 400) {
                            setState(() => _virtualRuleWidthPx += 2.0);
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 36),

            // Calibration Details Card
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    _buildInfoRow('PPI Détecté par l\'OS', '${screeningContext.ppi.toStringAsFixed(1)} PPI'),
                    const Divider(height: 24),
                    _buildInfoRow('PPI Étalonné (Matériel)', '${calculatedPpi.toStringAsFixed(1)} PPI', isHighlighted: true),
                    const Divider(height: 24),
                    _buildInfoRow('Précision Optotype', calculatedPpi > 100 ? 'Excellente (≥ 1 minute d\'arc)' : 'Modérée'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),

            CaredriveButton(
              label: AppLocalizations.of(context)!.etalonnageEtContinuer,
              onPressed: () {
                ref.read(screeningContextProvider.notifier).updatePpi(calculatedPpi);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(AppLocalizations.of(context)!.ppiEtalonneSucces(calculatedPpi.toStringAsFixed(1)))),
                );
                context.pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String title, String value, {bool isHighlighted = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: TextStyle(fontSize: 14, color: isHighlighted ? AppColors.primaryBlue : AppColors.textSecondary, fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal)),
        Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isHighlighted ? AppColors.primaryBlue : AppColors.textDark)),
      ],
    );
  }
}

class _RulerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primaryBlue
      ..strokeWidth = 1.5;

    const divisions = 10;
    final step = size.width / divisions;

    for (int i = 0; i <= divisions; i++) {
      final x = i * step;
      final height = (i == 0 || i == divisions || i == divisions ~/ 2) ? 18.0 : 10.0;
      canvas.drawLine(Offset(x, 0), Offset(x, height), paint);
      canvas.drawLine(Offset(x, size.height), Offset(x, size.height - height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
