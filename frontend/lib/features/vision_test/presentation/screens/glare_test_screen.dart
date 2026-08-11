import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/voice_alert.dart';
import '../../domain/entities/clinical_test_models.dart';
import '../../domain/services/glare_engine.dart';
import '../../domain/services/screen_brightness_service.dart';
import '../../domain/services/snellen_engine.dart';
import '../providers/test_session_provider.dart';
import '../widgets/snellen_e_widget.dart';
import '../widgets/test_instruction_dialog.dart';

/// Étape du protocole d'éblouissement.
enum GlarePhase {
  instruction,
  haloExposure, // Exposition répétée par halo lumineux + Croix rouge centrale (1.5 à 2 min)
  optotypeDisplay, // Extinction de l'éblouissement + E de Snellen + Chrono de récupération TR
  feedback, // Visualisation du temps de récupération & validation
  calculating, // "Le test est en cours..."
}

/// Écran de test d'éblouissement clinique et temps de récupération maculaire (TR).
class GlareTestScreen extends ConsumerStatefulWidget {
  const GlareTestScreen({super.key});

  @override
  ConsumerState<GlareTestScreen> createState() => _GlareTestScreenState();
}

class _GlareTestScreenState extends ConsumerState<GlareTestScreen>
    with TickerProviderStateMixin {
  final GlareEngine _glareEngine = GlareEngine();
  final SnellenEngine _snellenEngine = SnellenEngine();
  final ScreenBrightnessService _brightnessService = DefaultScreenBrightnessService();

  static const int _totalTrials = 1;
  int _trialIndex = 0;

  GlarePhase _phase = GlarePhase.instruction;

  // Timers et animation de halo lumineux
  Timer? _exposureTimer;
  Timer? _strobeTimer;
  int _exposureSecondsLeft = 70; // 1.5 minutes d'exposition répétée
  static const int _totalExposureDuration = 70;

  DateTime? _recoveryChronoStart;

  late AnimationController _haloController;
  late Animation<double> _haloAnimation;

  late AnimationController _breathController;
  late Animation<double> _breathAnimation;

  late AnimationController _floatController;
  late Animation<double> _floatAnimation;

  // Cible et réponses
  SnellenEOrientation _currentOrientation = SnellenEOrientation.right;
  bool? _lastCorrect;
  double _lastRecoverySeconds = 0.0;
  final List<GlareTrialResult> _trialsResults = [];

  @override
  void initState() {
    super.initState();

    _haloController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000), // 200 BPM (300 ms/cycle)
    );
    _haloAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _haloController, curve: Curves.easeInOut),
    );

    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _breathAnimation = Tween<double>(begin: 0.98, end: 1.04).animate(
      CurvedAnimation(parent: _breathController, curve: Curves.easeInOut),
    );

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );
    _floatAnimation = Tween<double>(begin: -4.0, end: 4.0).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showInstructionModal();
    });
  }

  @override
  void dispose() {
    _exposureTimer?.cancel();
    _strobeTimer?.cancel();
    _haloController.dispose();
    _breathController.dispose();
    _floatController.dispose();
    _brightnessService.resetBrightness();
    super.dispose();
  }

  void _showInstructionModal() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => TestInstructionDialog(
        title: 'Test d\'Éblouissement par Halo Lumineux',
        description:
            'Évaluation de la récupération maculaire après une exposition prolongée par halo lumineux blanc stroboscopique sur page noire.',
        icon: Icons.wb_sunny_rounded,
        bulletPoints: const [
          'Essai d\'éblouissement unique (1.5 min)',
          'Fixez la croix rouge centrale sur la page noire',
          'Un halo de lumière blanc très clair clignote au centre sans bouger',
          'Dès que le halo s\'éteint, lisez l\'orientation du E de Snellen',
          'Appuyez rapidement sur la flèche correspondante sur le pavé tactile',
        ],
        onStart: () {
          _startHaloExposure();
        },
      ),
    );
  }

  Future<void> _startHaloExposure() async {
    _currentOrientation = _snellenEngine.getRandomOrientation();
    _lastCorrect = null;
    _exposureSecondsLeft = _totalExposureDuration;

    setState(() {
      _phase = GlarePhase.haloExposure;
    });

    await _brightnessService.setMaxBrightness();
    _haloController.repeat(reverse: true);
    _breathController.repeat(reverse: true);
    _floatController.repeat(reverse: true);

    VoiceAlert.speak('Fixez la croix rouge centrale pendant les halos lumineux.');

    // Compte à rebours d'exposition 1.5 minutes (90 sec)
    _exposureTimer?.cancel();
    _exposureTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_exposureSecondsLeft > 1) {
          _exposureSecondsLeft--;
        } else {
          timer.cancel();
          _endExposureAndShowOptotype();
        }
      });
    });
  }

  Future<void> _endExposureAndShowOptotype() async {
    _exposureTimer?.cancel();
    _strobeTimer?.cancel();
    _haloController.stop();
    _breathController.stop();
    _floatController.stop();
    await _brightnessService.resetBrightness();

    setState(() {
      _phase = GlarePhase.optotypeDisplay;
      _recoveryChronoStart = DateTime.now(); // Le chrono démarre exactement à l'extinction du halo
    });

    VoiceAlert.speak('Indiquez l\'orientation du E de Snellen.');
  }

  void _submitAnswer(SnellenEOrientation userResponse) {
    if (_phase != GlarePhase.optotypeDisplay || _recoveryChronoStart == null) return;

    final now = DateTime.now();
    final recoveryTimeSeconds = now.difference(_recoveryChronoStart!).inMilliseconds / 1000.0;
    final isCorrect = userResponse == _currentOrientation;

    _lastRecoverySeconds = recoveryTimeSeconds;
    _lastCorrect = isCorrect;

    final trial = GlareTrialResult(
      trialIndex: _trialIndex + 1,
      flashDurationMs: _totalExposureDuration * 1000.0,
      recoveryTimeSeconds: recoveryTimeSeconds,
      expectedDirection: _currentOrientation.symbol,
      userResponseDirection: userResponse.symbol,
      isCorrect: isCorrect,
      timestamp: DateTime.now(),
    );

    _trialsResults.add(trial);

    // Enregistrement Riverpod
    final notifier = ref.read(testSessionProvider.notifier);
    notifier.answerGlare(userResponse.symbol, isCorrect);
    notifier.recordGlareRecovery(
      recoveryTimeSeconds: recoveryTimeSeconds,
      correct: isCorrect,
      direction: userResponse.symbol,
    );

    setState(() {
      _phase = GlarePhase.feedback;
    });

    Future.delayed(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      _trialIndex++;
      if (_trialIndex >= _totalTrials) {
        _finishTestSession();
      } else {
        _startHaloExposure();
      }
    });
  }

  Future<void> _finishTestSession() async {
    setState(() {
      _phase = GlarePhase.calculating;
    });

    final compiledResult = _glareEngine.compileResult(_trialsResults);
    await _glareEngine.completeTrial();
    debugPrint('Éblouissement compilé: TR Moyen=${compiledResult.meanRecoveryTimeSeconds}s');

    await Future.delayed(const Duration(milliseconds: 1000));

    if (!mounted) return;
    context.go('/resultats');
  }

  String _formatTimer(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // En-tête de progression
            _buildTopProgressHeader(),

            // Zone d'épreuve principale
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // 1. Phase d'exposition Halo Lumineux stroboscopique avec croix rouge centrale
                  if (_phase == GlarePhase.haloExposure) _buildHaloExposureOverlay(),

                  // 2. Affichage Croix rouge fixe et Optotype Snellen E (Phase Snellen E)
                  if (_phase == GlarePhase.optotypeDisplay || _phase == GlarePhase.feedback)
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.add,
                            color: Colors.redAccent,
                            size: 28,
                          ),
                          const SizedBox(height: 12),
                          SnellenEWidget(
                            size: 110,
                            orientation: _currentOrientation,
                            color: Colors.white,
                            showFeedbackBorder: _phase == GlarePhase.feedback,
                            isCorrectFeedback: _lastCorrect,
                          ),
                          const SizedBox(height: 16),
                          if (_phase == GlarePhase.feedback)
                            Text(
                              'TR : ${_lastRecoverySeconds.toStringAsFixed(1)} s '
                              '${_lastRecoverySeconds <= 30 ? '· Récupération OK' : '· Récupération lente (>30s)'}',
                              style: TextStyle(
                                color: _lastRecoverySeconds <= 30
                                    ? AppColors.secondary
                                    : AppColors.error,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                        ],
                      ),
                    ),

                  // 3. Écran de calculs en cours
                  if (_phase == GlarePhase.calculating) _buildCalculatingOverlay(),
                ],
              ),
            ),

            // Pavé de réponse D-pad Snellen E
            if (_phase == GlarePhase.optotypeDisplay) _buildDPadAnswers(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildTopProgressHeader() {
    final progress = _phase == GlarePhase.haloExposure
        ? (1.0 - (_exposureSecondsLeft / _totalExposureDuration))
        : ((_trialIndex + 1) / _totalTrials);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.close, color: AppColors.outlineVariant),
                onPressed: () => context.go('/dashboard'),
              ),
              const Spacer(),
              Text(
                _phase == GlarePhase.haloExposure
                    ? 'Exposition Halo — ${_formatTimer(_exposureSecondsLeft)}'
                    : 'Test Snellen E — Essai ${_trialIndex + 1}/$_totalTrials',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              if (_phase == GlarePhase.haloExposure)
                TextButton(
                  onPressed: _endExposureAndShowOptotype,
                  child: const Text('Passer', style: TextStyle(color: AppColors.secondary)),
                )
              else
                const SizedBox(width: 40),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              backgroundColor: AppColors.outlineVariant.withValues(alpha: 0.3),
              valueColor: AlwaysStoppedAnimation(
                _phase == GlarePhase.haloExposure ? Colors.amber : AppColors.secondary,
              ),
              minHeight: 4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHaloExposureOverlay() {
    return AnimatedBuilder(
      animation: Listenable.merge([_haloController, _breathController, _floatController]),
      builder: (context, child) {
        final haloVal = _haloAnimation.value;
        final breathVal = _breathAnimation.value;
        final floatVal = _floatAnimation.value;

        return Container(
          width: double.infinity,
          height: double.infinity,
          color: Colors.black, // Page 100% noire
          child: Stack(
            alignment: Alignment.center,
            children: [
              // 1. Halo lumineux avec effet de respiration (zoom), flottement (y-translation) et pulsation
              Transform.translate(
                offset: Offset(0, floatVal),
                child: Transform.scale(
                  scale: breathVal,
                  child: Opacity(
                    opacity: 0.25 + (0.75 * haloVal), // Clignotement / pulsation (25% à 100%)
                    child: Container(
                      width: 280 + haloVal * 60,
                      height: 280 + haloVal * 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withValues(alpha: 0.95),
                            blurRadius: 90 + haloVal * 60, // 90 à 150 px
                            spreadRadius: 35 + haloVal * 25,
                          ),
                          BoxShadow(
                            color: Colors.white.withValues(alpha: 0.8),
                            blurRadius: 160 + haloVal * 40,
                            spreadRadius: 75 + haloVal * 25,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // 2. Croix de fixation rouge centrale immobile
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.92),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.redAccent, width: 3),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.red,
                      blurRadius: 18,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.add,
                    color: Colors.redAccent,
                    size: 40,
                  ),
                ),
              ),

              // 3. Consigne au bas de l'écran
              Positioned(
                bottom: 30,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.center_focus_strong, color: Colors.white, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'FIXEZ LA CROIX ROUGE CENTRALE',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDPadAnswers() {
    return SizedBox(
      width: 260,
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        children: [
          const SizedBox(),
          _dPadButton(Icons.arrow_upward, SnellenEOrientation.up),
          const SizedBox(),
          _dPadButton(Icons.arrow_back, SnellenEOrientation.left),
          const SizedBox(),
          _dPadButton(Icons.arrow_forward, SnellenEOrientation.right),
          const SizedBox(),
          _dPadButton(Icons.arrow_downward, SnellenEOrientation.down),
          const SizedBox(),
        ],
      ),
    );
  }

  Widget _dPadButton(IconData icon, SnellenEOrientation orientation) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF1E2228),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: EdgeInsets.zero,
      ),
      onPressed: () => _submitAnswer(orientation),
      child: Icon(icon, size: 28),
    );
  }

  Widget _buildCalculatingOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.9),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            CircularProgressIndicator(color: AppColors.secondary),
            SizedBox(height: 20),
            Text(
              'Le test est en cours...',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Calcul du temps moyen de récupération maculaire.',
              style: TextStyle(color: AppColors.outlineVariant, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
