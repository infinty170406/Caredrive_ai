import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/entities/test_entities.dart';
import '../providers/fatigue_provider.dart';
import 'contrast_acuity_test_screen.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';

class CffTestScreen extends ConsumerStatefulWidget {
  static const String routeName = '/cff-test';

  const CffTestScreen({super.key});

  @override
  ConsumerState<CffTestScreen> createState() => _CffTestScreenState();
}

class _CffTestScreenState extends ConsumerState<CffTestScreen> with TickerProviderStateMixin {
  static const int _maxTrials = 2;
  int _currentTrial = 1;

  double _currentFrequencyHz = 60.0;
  final double _minFrequencyHz = 25.0;
  final double _decrementStepHz = 1.5; // 1.5 Hz par étape (7.5 Hz/s)

  bool _isRunning = false;
  bool _isLightVisible = true;
  Ticker? _flickerTicker;
  Ticker? _decrementTicker;
  Duration _lastFlickerTime = Duration.zero;
  Duration _lastDecrementTime = Duration.zero;

  final List<double> _trialResults = [];
  bool _trialFinished = false;

  @override
  void dispose() {
    _flickerTicker?.dispose();
    _decrementTicker?.dispose();
    super.dispose();
  }

  void _startTrial() {
    setState(() {
      _isRunning = true;
      _trialFinished = false;
      _currentFrequencyHz = 60.0;
      _isLightVisible = true;
      _lastFlickerTime = Duration.zero;
      _lastDecrementTime = Duration.zero;
    });

    _startFlickerTicker();
    _startDecrementTicker();
  }

  void _startFlickerTicker() {
    _flickerTicker?.dispose();
    _flickerTicker = createTicker(_onFlickerTick)..start();
  }

  void _startDecrementTicker() {
    _decrementTicker?.dispose();
    _decrementTicker = createTicker(_onDecrementTick)..start();
  }

  void _onFlickerTick(Duration elapsed) {
    if (!_isRunning) return;

    final halfPeriodMs = (1000 / (_currentFrequencyHz * 2)).round();
    final halfPeriod = Duration(milliseconds: halfPeriodMs);

    if (elapsed - _lastFlickerTime >= halfPeriod) {
      _lastFlickerTime = elapsed;
      if (mounted && _isRunning) {
        setState(() {
          _isLightVisible = !_isLightVisible;
        });
      }
    }
  }

  void _onDecrementTick(Duration elapsed) {
    if (!_isRunning) return;

    // Décrémenter la fréquence toutes les 200ms (7.5 Hz/s)
    if (elapsed - _lastDecrementTime >= const Duration(milliseconds: 200)) {
      _lastDecrementTime = elapsed;
      if (_currentFrequencyHz > _minFrequencyHz) {
        if (mounted) {
          setState(() {
            _currentFrequencyHz -= _decrementStepHz;
          });
        }
      } else {
        _stopTrial();
      }
    }
  }

  void _stopTrial() {
    _flickerTicker?.stop();
    _decrementTicker?.stop();
    _flickerTicker?.dispose();
    _decrementTicker?.dispose();
    _flickerTicker = null;
    _decrementTicker = null;

    setState(() {
      _isRunning = false;
      _trialFinished = true;
      _trialResults.add(_currentFrequencyHz);
    });
  }

  void _nextTrialOrFinish() {
    if (_currentTrial < _maxTrials) {
      setState(() {
        _currentTrial++;
        _trialFinished = false;
      });
    } else {
      final meanThreshold =
          _trialResults.reduce((a, b) => a + b) / _trialResults.length;
      final cffResult = CffResult(
        thresholdHz: meanThreshold,
        trialThresholds: _trialResults,
      );

      // Enregistrer le résultat de l'Étape 1 dans le provider
      ref.read(fatigueProvider.notifier).setCffResult(cffResult);

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => ContrastAcuityTestScreen(cffResult: cffResult),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        if (event.logicalKey == LogicalKeyboardKey.space ||
            event.logicalKey == LogicalKeyboardKey.enter) {
          if (_isRunning) {
            _stopTrial();
          } else if (_trialFinished) {
            _nextTrialOrFinish();
          } else {
            _startTrial();
          }
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primaryNavy),
          onPressed: () => context.go('/dashboard'),
        ),
        title: Row(
          children: [
            Image.asset('assets/images/logo.png', height: 30, fit: BoxFit.contain),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                AppLocalizations.of(context)!.fatigueVisuelleCff,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: AppColors.primaryNavy,
                ),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: DesktopCenteredContent(
          maxWidth: 720,
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
            children: [
              // Step Indicator Badge
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primaryNavy.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.remove_red_eye_rounded, size: 16, color: AppColors.primaryNavy),
                    SizedBox(width: 6),
                    Text(
                      'Étape 1/3 • Seuil CFF (Fusion Lumineuse)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryNavy,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ],
                ),
              ),

              // Header Status Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primaryNavy.withValues(alpha: 0.12)),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryNavy.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Essai $_currentTrial / $_maxTrials',
                      style: const TextStyle(
                        color: AppColors.primaryNavy,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _isRunning
                            ? '${_currentFrequencyHz.toStringAsFixed(1)} Hz'
                            : 'Prêt',
                        style: const TextStyle(
                          color: AppColors.primaryNavy,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(AppLocalizations.of(context)!.observezLeDisqueCiDessousDesQueLa,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
              const Spacer(),

              // Clinical Dark Box Stimulus Container for Optic Isolation
              Flexible(
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(
                    minHeight: 160,
                    maxHeight: 240,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.primaryNavy.withValues(alpha: 0.3)),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 12,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isRunning
                            ? (_isLightVisible
                                ? Colors.amberAccent
                                : const Color(0xFF0F172A))
                            : Colors.amberAccent.withValues(alpha: 0.4),
                        boxShadow: _isRunning && _isLightVisible
                            ? [
                                BoxShadow(
                                  color: Colors.amberAccent.withValues(alpha: 0.8),
                                  blurRadius: 35,
                                  spreadRadius: 10,
                                )
                              ]
                            : [],
                      ),
                      child: !_isRunning && !_trialFinished
                          ? const Center(
                              child: Text(
                                'Appuyez sur\nDémarrer',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
              ),

              const Spacer(),

              // Controls
              if (!_isRunning && !_trialFinished)
                CaredriveButton(
                  label: AppLocalizations.of(context)!.demarrerCetEssai,
                  icon: Icons.play_arrow_rounded,
                  onPressed: _startTrial,
                ),

              if (_isRunning)
                SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: ElevatedButton.icon(
                    onPressed: _stopTrial,
                    icon: const Icon(Icons.flash_on_rounded, color: Colors.black),
                    label: const Text(
                      'J\'aperçois le Clignotement !',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 4,
                    ),
                  ),
                ),

              if (!_isRunning && _trialFinished)
                Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.secondaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Seuil capturé : ${_trialResults.last.toStringAsFixed(1)} Hz',
                        style: const TextStyle(
                          color: AppColors.onSecondaryContainer,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    CaredriveButton(
                      label: _currentTrial < _maxTrials
                          ? 'Essai Suivant'
                          : 'Passer au Test de Contraste',
                      icon: Icons.arrow_forward_rounded,
                      onPressed: _nextTrialOrFinish,
                    ),
                  ],
                ),
            ],
          ),
        ),
        ),
      ),
      ),
    );
  }
}