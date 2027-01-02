import 'dart:math' as math;
import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/ai/optotype_calculator.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../providers/screening_context_provider.dart';

class ScreenCalibrationScreen extends ConsumerStatefulWidget {
  const ScreenCalibrationScreen({super.key});

  @override
  ConsumerState<ScreenCalibrationScreen> createState() =>
      _ScreenCalibrationScreenState();
}

class _ScreenCalibrationScreenState
    extends ConsumerState<ScreenCalibrationScreen> {
  // Target physical size: 50 mm (5 cm)
  static const double targetMm = 50.0;
  static const List<double> _desktopDistancePresetsCm = [40, 60, 80, 100];
  static const List<double> _monitorDiagonalPresetsInches = [
    13.3,
    14.0,
    15.6,
    24.0,
    27.0,
  ];

  // Adjusted width in logical pixels
  double _virtualRuleWidthPx = 180.0;
  late double _workingDistanceCm;

  @override
  void initState() {
    super.initState();
    final ctx = ref.read(screeningContextProvider);
    _workingDistanceCm = ctx.distanceCm > 0 ? ctx.distanceCm : 60.0;
    if (ctx.ppi > 40 && ctx.ppi < 400) {
      _virtualRuleWidthPx = (ctx.ppi * (targetMm / 25.4)).clamp(80.0, 460.0);
    }
  }

  void _applyDiagonalPreset(double diagonalInches) {
    final view = View.of(context);
    final logicalSize = view.physicalSize / view.devicePixelRatio;
    final diagPx = math.sqrt(
      logicalSize.width * logicalSize.width +
          logicalSize.height * logicalSize.height,
    );
    if (diagPx <= 0 || diagonalInches <= 0) return;
    final logicalPpi = diagPx / diagonalInches;
    final estimatedWidthPx = (logicalPpi * (targetMm / 25.4)).clamp(80.0, 460.0);
    setState(() {
      _virtualRuleWidthPx = estimatedWidthPx;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screeningContext = ref.watch(screeningContextProvider);
    // Calculated logical PPI = (width in logical px / (targetMm / 25.4))
    final calculatedPpi = (_virtualRuleWidthPx / (targetMm / 25.4));
    final minDist10TenthsCm = OptotypeCalculator.minimumDistanceMm(
          acuity: 1.0,
          ppi: calculatedPpi,
        ) /
        10.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.etalonnageResolutionEcranPpi),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Instructions Card
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  color: Colors.blue.shade50,
                  child: const Padding(
                    padding: EdgeInsets.all(18.0),
                    child: Row(
                      children: [
                        Icon(Icons.straighten_rounded,
                            size: 36, color: AppColors.primaryBlue),
                        SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            'Plaquez un ruban à mesurer ou une règle physique sur l\'écran. '
                            'Ajustez le curseur ou les boutons + et - pour que la ligne bleue ci-dessous mesure exactement 5 cm (50 mm).',
                            style: TextStyle(
                                fontSize: 14,
                                height: 1.4,
                                color: AppColors.textDark),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Quick Monitor Diagonal Presets (Desktop helper)
                Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pré-réglage rapide selon la diagonale de votre écran PC',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryNavy,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _monitorDiagonalPresetsInches.map((inches) {
                            return ActionChip(
                              avatar: const Icon(Icons.desktop_windows_rounded,
                                  size: 16),
                              label: Text('${inches.toStringAsFixed(1)}"'),
                              onPressed: () => _applyDiagonalPreset(inches),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Virtual Ruler Display Area
                Center(
                  child: Column(
                    children: [
                      const Text(
                        'Règle Virtuelle d\'Étalonnage (Cible : 5 cm)',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),

                      // Interactive Ruler Widget
                      Container(
                        width: _virtualRuleWidthPx,
                        height: 60,
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withValues(alpha: 0.15),
                          border: Border.all(
                              color: AppColors.primaryBlue, width: 3),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _RulerPainter(),
                              ),
                            ),
                            Center(
                              child: Text(
                                AppLocalizations.of(context)!.t_50Cm,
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
                      const SizedBox(height: 16),

                      Slider(
                        value: _virtualRuleWidthPx.clamp(80.0, 460.0),
                        min: 80.0,
                        max: 460.0,
                        divisions: 190,
                        label: '${_virtualRuleWidthPx.toStringAsFixed(0)} px',
                        onChanged: (value) {
                          setState(() => _virtualRuleWidthPx = value);
                        },
                      ),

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
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(width: 16),
                          IconButton.filledTonal(
                            iconSize: 32,
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () {
                              if (_virtualRuleWidthPx < 460) {
                                setState(() => _virtualRuleWidthPx += 2.0);
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Working distance selector for Desktop / Mobile
                Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Distance de test œil – écran',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryNavy,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Sur ordinateur, une distance de 60 à 100 cm garantit un rendu sans crénelage pour 10/10 (minimum calculé : ${minDist10TenthsCm.toStringAsFixed(0)} cm).',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: _desktopDistancePresetsCm.map((dist) {
                            final selected =
                                (_workingDistanceCm - dist).abs() < 1.0;
                            return ChoiceChip(
                              label: Text('${dist.toInt()} cm'),
                              selected: selected,
                              onSelected: (_) {
                                setState(() => _workingDistanceCm = dist);
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Calibration Details Card
                Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      children: [
                        _buildInfoRow('PPI Détecté par l\'OS',
                            '${screeningContext.ppi.toStringAsFixed(1)} PPI'),
                        const Divider(height: 24),
                        _buildInfoRow('PPI Étalonné (Matériel)',
                            '${calculatedPpi.toStringAsFixed(1)} PPI',
                            isHighlighted: true),
                        const Divider(height: 24),
                        _buildInfoRow('Distance de dépistage',
                            '${_workingDistanceCm.toStringAsFixed(0)} cm'),
                        const Divider(height: 24),
                        _buildInfoRow(
                          'Précision Optotype (10/10)',
                          _workingDistanceCm >= minDist10TenthsCm
                              ? 'Excellente (≥ 1 px/trait)'
                              : 'Reculez à ≥ ${minDist10TenthsCm.toStringAsFixed(0)} cm',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                CaredriveButton(
                  label: AppLocalizations.of(context)!.etalonnageEtContinuer,
                  onPressed: () {
                    final notifier = ref.read(screeningContextProvider.notifier);
                    notifier.updatePpi(calculatedPpi);
                    notifier.updateWorkingDistanceCm(_workingDistanceCm);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          AppLocalizations.of(context)!
                              .ppiEtalonneSucces(calculatedPpi.toStringAsFixed(1)),
                        ),
                      ),
                    );
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/dashboard');
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String title, String value,
      {bool isHighlighted = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 14,
              color: isHighlighted
                  ? AppColors.primaryBlue
                  : AppColors.textSecondary,
              fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: isHighlighted ? AppColors.primaryBlue : AppColors.textDark,
          ),
        ),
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
      final height =
          (i == 0 || i == divisions || i == divisions ~/ 2) ? 18.0 : 10.0;
      canvas.drawLine(Offset(x, 0), Offset(x, height), paint);
      canvas.drawLine(
          Offset(x, size.height), Offset(x, size.height - height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
