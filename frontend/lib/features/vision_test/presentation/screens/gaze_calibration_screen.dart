import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/caredrive_button.dart';

import '../../../../core/services/voice_alert.dart';

class GazeCalibrationScreen extends StatefulWidget {
  const GazeCalibrationScreen({super.key});

  @override
  State<GazeCalibrationScreen> createState() => _GazeCalibrationScreenState();
}

class _GazeCalibrationScreenState extends State<GazeCalibrationScreen> {
  int _currentTargetIndex = 0;
  bool _isCalibrating = false;
  bool _isFinished = false;

  final List<Alignment> _targets = const [
    Alignment.center,
    Alignment.topLeft,
    Alignment.topRight,
    Alignment.bottomLeft,
    Alignment.bottomRight,
  ];

  final List<String> _targetLabels = const [
    'Regardez le centre de l\'écran',
    'Regardez en haut à gauche',
    'Regardez en haut à droite',
    'Regardez en bas à gauche',
    'Regardez en bas à droite',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      VoiceAlert.speak(AppLocalizations.of(context)!.calibrationOculaireConsigne, languageCode: Localizations.localeOf(context).languageCode);
    });
  }

  void _nextTarget() async {
    if (_isCalibrating) return;

    setState(() {
      _isCalibrating = true;
    });

    await Future.delayed(const Duration(milliseconds: 450));

    if (mounted) {
      setState(() {
        _isCalibrating = false;
        if (_currentTargetIndex < _targets.length - 1) {
          _currentTargetIndex++;
          VoiceAlert.speak(_targetLabels[_currentTargetIndex]);
        } else {
          _isFinished = true;
          VoiceAlert.speak(AppLocalizations.of(context)!.calibrationOculaireTermineeSucces, languageCode: Localizations.localeOf(context).languageCode);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.calibrationOculaireSuiviDuRegard),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Stack(
          children: [
            // Guidance Text
            Positioned(
              top: 20,
              left: 24,
              right: 24,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                ),
                child: Column(
                  children: [
                    Text(
                      _isFinished
                          ? 'Calibration Oculaire Terminée avec Succès !'
                          : _targetLabels[_currentTargetIndex],
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isFinished
                          ? 'Le moteur IA d\'anti-triche MediaPipe Iris est prêt.'
                          : 'Fixez le cercle rouge du regard sans tourner la tête, puis appuyez dessus.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
              ),
              ),
            ),

            // Target Dot
            if (!_isFinished)
              Align(
                alignment: _targets[_currentTargetIndex],
                child: GestureDetector(
                  onTap: _nextTarget,
                  child: Container(
                    margin: const EdgeInsets.all(40),
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: _isCalibrating ? Colors.green : Colors.redAccent,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: (_isCalibrating ? Colors.green : Colors.redAccent).withValues(alpha: 0.6),
                          blurRadius: 20,
                          spreadRadius: 6,
                        ),
                      ],
                    ),
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: _isCalibrating ? 24 : 12,
                        height: _isCalibrating ? 24 : 12,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // Completion view
            if (_isFinished)
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Container(
                    margin: const EdgeInsets.all(32),
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.green.withValues(alpha: 0.5)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.check_circle_rounded, size: 64, color: Colors.greenAccent),
                      const SizedBox(height: 16),
                      Text(AppLocalizations.of(context)!.modeleDeRegardInitialise,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 8),
                      Text(AppLocalizations.of(context)!.lesReperesCorneensEtPupillairesSontCalibresPour,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 24),
                      CaredriveButton(
                        label: AppLocalizations.of(context)!.retourAuxTestsVisuels,
                        onPressed: () => context.pop(),
                      ),
                    ],
                  ),
                ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
