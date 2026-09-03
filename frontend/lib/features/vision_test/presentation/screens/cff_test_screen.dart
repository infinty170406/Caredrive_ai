import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/entities/test_entities.dart';
import 'contrast_acuity_test_screen.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/caredrive_button.dart';
class CffTestScreen extends ConsumerStatefulWidget {
  static const String routeName = '/cff-test';

  const CffTestScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<CffTestScreen> createState() => _CffTestScreenState();
}

class _CffTestScreenState extends ConsumerState<CffTestScreen> {
  static const int _maxTrials = 3;
  int _currentTrial = 1;

  double _currentFrequencyHz = 60.0;
  final double _minFrequencyHz = 25.0;
  final double _decrementStepHz = 1.0;

  bool _isRunning = false;
  bool _isLightVisible = true;
  Timer? _flickerTimer;
  Timer? _stepTimer;

  final List<double> _trialResults = [];
  bool _trialFinished = false;

  @override
  void dispose() {
    _flickerTimer?.cancel();
    _stepTimer?.cancel();
    super.dispose();
  }

  void _startTrial() {
    setState(() {
      _isRunning = true;
      _trialFinished = false;
      _currentFrequencyHz = 60.0;
      _isLightVisible = true;
    });

    _scheduleNextFlicker();

    _stepTimer?.cancel();
    _stepTimer = Timer.periodic(const Duration(milliseconds: 250), (timer) {
      if (_currentFrequencyHz > _minFrequencyHz) {
        setState(() {
          _currentFrequencyHz -= _decrementStepHz;
        });
        _scheduleNextFlicker();
      } else {
        _stopTrial();
      }
    });
  }

  void _scheduleNextFlicker() {
    _flickerTimer?.cancel();
    final halfPeriodMs = (1000 / (_currentFrequencyHz * 2)).round();

    _flickerTimer = Timer(Duration(milliseconds: halfPeriodMs), () {
      if (mounted && _isRunning) {
        setState(() {
          _isLightVisible = !_isLightVisible;
        });
        _scheduleNextFlicker();
      }
    });
  }

  void _stopTrial() {
    _flickerTimer?.cancel();
    _stepTimer?.cancel();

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

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => ContrastAcuityTestScreen(cffResult: cffResult),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
            Text(AppLocalizations.of(context)!.fatigueVisuelleCff,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: AppColors.primaryNavy,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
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
                style: TextStyle(
                  color: AppColors.textDark,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
              const Spacer(),

              // Clinical Dark Box Stimulus Container for Optic Isolation
              Container(
                width: double.infinity,
                height: 240,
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
                    width: 150,
                    height: 150,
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
                    label: Text(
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
    );
  }
}
