import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/voice_alert.dart';
import '../../domain/entities/clinical_test_models.dart';
import '../../domain/services/glare_engine.dart';
import '../../domain/services/screen_brightness_service.dart';
import '../../domain/services/snellen_engine.dart';
import '../providers/test_session_provider.dart';
import '../widgets/stroboscopic_glare_widget.dart';
import '../widgets/snellen_e_widget.dart';
import '../widgets/test_instruction_dialog.dart';
/// Étape du protocole d'éblouissement clinique.
enum GlarePhase {
  instruction,
  haloExposure, // Exposition répétée par stimulus éblouissant unifié
  optotypeDisplay, // Extinction éblouissement + Optotype Snellen E + Chrono de récupération TR
  feedback, // Visualisation du temps de récupération & validation
  calculating, // "Calcul de la récupération maculaire..."
}

/// Écran de test d'éblouissement clinique et temps de récupération maculaire (TR).
class GlareTestScreen extends ConsumerStatefulWidget {
  /// Nombre d'essais cliniques (défaut 1 selon protocole simplifié)
  final int totalTrials;

  const GlareTestScreen({
    super.key,
    this.totalTrials = 1,
  });

  @override
  ConsumerState<GlareTestScreen> createState() => _GlareTestScreenState();
}

class _GlareTestScreenState extends ConsumerState<GlareTestScreen>
    with WidgetsBindingObserver {
  final GlareEngine _glareEngine = GlareEngine();
  final SnellenEngine _snellenEngine = SnellenEngine();
  final ScreenBrightnessService _brightnessService = DefaultScreenBrightnessService();
  final GlobalKey<StroboscopicGlareWidgetState> _strobeKey = GlobalKey();

  late final int _totalTrials;
  int _trialIndex = 0;

  GlarePhase _phase = GlarePhase.instruction;

  // Timers et exposition
  Timer? _exposureTimer;
  int _exposureSecondsLeft = 10; // 10s d'exposition par stimulus éblouissant (rapide et confortable)
  static const int _totalExposureDuration = 10;
  
  // Sécurité : durée max d'exposition à la luminosité max (ms)
  static const int _maxBrightnessDurationMs = 60000; // 60s max sécurité
  DateTime? _brightnessMaxStartTime;

  bool _isExposureRunning = false;
  DateTime? _exposureStartTime;
  final Stopwatch _recoveryStopwatch = Stopwatch();

  // Cible Snellen et réponses
  SnellenEOrientation _currentOrientation = SnellenEOrientation.right;
  bool? _lastCorrect;
  double _lastRecoverySeconds = 0.0;
  final List<GlareTrialResult> _trialsResults = [];

  @override
  void initState() {
    super.initState();
    _totalTrials = widget.totalTrials;
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showInstructionModal();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _exposureTimer?.cancel();
    _recoveryStopwatch.stop();
    _strobeKey.currentState?.stopEffect();
    _brightnessService.resetBrightness();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.inactive) {
      _interruptTestImmediate();
    }
  }

  Future<void> _interruptTestImmediate() async {
    _exposureTimer?.cancel();
    _isExposureRunning = false;
    _brightnessMaxStartTime = null; // Reset sécurité
    _recoveryStopwatch.stop();
    _strobeKey.currentState?.stopEffect();
    try {
      await _brightnessService.resetBrightness();
    } catch (e) {
      debugPrint('Error resetting brightness on interrupt: $e');
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Exposition interrompue pour votre sécurité.'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 2),
      ),
    );
    context.go('/dashboard');
  }

  void _showInstructionModal() {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => TestInstructionDialog(
        title: l10n.resistanceALeblouissementTitle,
        description: l10n.evaluationCliniqueRemanence,
        icon: Icons.wb_sunny_rounded,
        bulletPoints: [
          l10n.fixezLaCroixAuCentre,
          l10n.stimulusVariationsLuminance,
          l10n.desEblouissementLisez,
          l10n.appuyezFloucheCorrespondante,
          '⚠️ Avertissement médical : Ce test comporte une exposition lumineuse intense. Déconseillé ou à réaliser sous surveillance pour les personnes photosensibles, migraineuses ou épileptiques.',
          'Un bouton d\'arrêt d\'urgence permet d\'interrompre l\'exposition à tout moment.',
        ],
        onStart: () {
          _startHaloExposure();
        },
      ),
    );
  }

  Future<void> _startHaloExposure() async {
    if (_isExposureRunning) return;
    _isExposureRunning = true;
    _currentOrientation = _snellenEngine.getRandomOrientation();
    _lastCorrect = null;
    _exposureSecondsLeft = _totalExposureDuration;
    _exposureStartTime = DateTime.now();
    _brightnessMaxStartTime = DateTime.now(); // Track pour sécurité

    setState(() {
      _phase = GlarePhase.haloExposure;
    });

    final voiceInstruction = AppLocalizations.of(context)!.glareTestVoiceInstruction1;
    final localeCode = Localizations.localeOf(context).languageCode;
    try {
      await _brightnessService.setMaxBrightness();
    } catch (e) {
      debugPrint('Error setting max brightness: $e');
    }
    VoiceAlert.speak(
      voiceInstruction,
      languageCode: localeCode,
    );

    _exposureTimer?.cancel();
    _exposureTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      
      // SÉCURITÉ : Vérifier durée max luminosité maximale
      if (_brightnessMaxStartTime != null) {
        final elapsedMs = DateTime.now().difference(_brightnessMaxStartTime!).inMilliseconds;
        if (elapsedMs >= _maxBrightnessDurationMs) {
          timer.cancel();
          debugPrint('⚠️ SÉCURITÉ: Durée max luminosité atteinte, arrêt automatique');
          _endExposureAndShowOptotype();
          return;
        }
      }
      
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
    if (!_isExposureRunning && _phase != GlarePhase.haloExposure) return;
    _isExposureRunning = false;
    _exposureTimer?.cancel();
    _brightnessMaxStartTime = null; // Reset sécurité
    _strobeKey.currentState?.stopEffect();
    try {
      await _brightnessService.setReasonableBrightness();
    } catch (e) {
      debugPrint('Error setting reasonable brightness: $e');
    }

    if (!mounted) return;
    setState(() {
      _phase = GlarePhase.optotypeDisplay;
      _recoveryStopwatch.reset();
      _recoveryStopwatch.start();
    });

    VoiceAlert.speak(
      AppLocalizations.of(context)!.glareTestVoiceInstruction2,
      languageCode: Localizations.localeOf(context).languageCode,
    );
  }

  void _submitAnswer(SnellenEOrientation userResponse) {
    if (_phase != GlarePhase.optotypeDisplay) return;

    final now = DateTime.now();
    _recoveryStopwatch.stop();
    final recoveryTimeSeconds = _recoveryStopwatch.elapsedMilliseconds / 1000.0;
    final isCorrect = userResponse == _currentOrientation;

    _lastRecoverySeconds = recoveryTimeSeconds;
    _lastCorrect = isCorrect;

    const clinicalFlashFrequencyHz = 1.8;
    final trial = GlareTrialResult(
      trialIndex: _trialIndex + 1,
      exposureDurationMs: _totalExposureDuration * 1000.0,
      flashDurationMs: 1400.0,
      flashFrequencyHz: clinicalFlashFrequencyHz,
      peakIntensity: 0.95,
      contrastLevel: 1.0,
      recoveryTimeSeconds: recoveryTimeSeconds,
      expectedDirection: _currentOrientation.symbol,
      userResponseDirection: userResponse.symbol,
      isCorrect: isCorrect,
      timestamp: DateTime.now(),
      testStartTime: _exposureStartTime,
      testEndTime: now,
    );

    _trialsResults.add(trial);

    // Enregistrement Riverpod state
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

    Future.delayed(const Duration(milliseconds: 700), () {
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

    await Future.delayed(const Duration(milliseconds: 350));

    if (!mounted) return;
    context.go('/resultats');
  }

  Future<void> _abortTest() async {
    await _interruptTestImmediate();
    if (!mounted) return;
    context.go('/dashboard');
  }

  String _formatTimer(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final key = event.logicalKey;

        if (_phase == GlarePhase.haloExposure &&
            key == LogicalKeyboardKey.escape) {
          _interruptTestImmediate();
          return KeyEventResult.handled;
        }

        if (_phase == GlarePhase.optotypeDisplay) {
          if (key == LogicalKeyboardKey.arrowUp) {
            _submitAnswer(SnellenEOrientation.up);
            return KeyEventResult.handled;
          }
          if (key == LogicalKeyboardKey.arrowDown) {
            _submitAnswer(SnellenEOrientation.down);
            return KeyEventResult.handled;
          }
          if (key == LogicalKeyboardKey.arrowLeft) {
            _submitAnswer(SnellenEOrientation.left);
            return KeyEventResult.handled;
          }
          if (key == LogicalKeyboardKey.arrowRight) {
            _submitAnswer(SnellenEOrientation.right);
            return KeyEventResult.handled;
          }
        }

        return KeyEventResult.ignored;
      },
      child: Scaffold(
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
                  // 1. Phase d'exposition ÉBLouissement STROBOSCOPIQUE BRUTAL (15 Hz)
                  if (_phase == GlarePhase.haloExposure)
                    StroboscopicGlareWidget(
                      key: _strobeKey,
                      fixationSize: 36.0,
                      flashFrequencyHz: 15.0, // 15 flashes/seconde = ULTRA RAPIDE
                      exposureDuration: const Duration(seconds: _totalExposureDuration),
                      flashColor: Colors.white,
                      darkColor: Colors.black,
                      onExposureCompleted: _endExposureAndShowOptotype,
                    ),

                  // Consigne centrale et bouton d'arrêt d'urgence au bas
                  if (_phase == GlarePhase.haloExposure)
                    Positioned(
                      bottom: 24,
                      left: 16,
                      right: 16,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.center_focus_strong, color: Colors.white, size: 18),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      AppLocalizations.of(context)!.fixezLaCroixRougeCentrale,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        letterSpacing: 1.0,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              onPressed: _interruptTestImmediate,
                              icon: const Icon(Icons.stop_circle_outlined, color: Colors.white, size: 20),
                              label: const Text(
                                "ARRÊTER L'ÉBLOUISSEMENT",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFD32F2F),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  side: const BorderSide(color: Colors.white, width: 1.5),
                                ),
                                elevation: 4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // 2. Affichage Optotype Snellen E (Phase de mesure TR)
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
            if (_phase == GlarePhase.optotypeDisplay)
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: _buildDPadAnswers(),
                ),
              ),
            const SizedBox(height: 20),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildTopProgressHeader() {
    final progress = _phase == GlarePhase.haloExposure
        ? (1.0 - (_exposureSecondsLeft / _totalExposureDuration))
        : ((_trialIndex + 1) / _totalTrials);

    final isExposure = _phase == GlarePhase.haloExposure;
    const headerTextColor = Colors.white;
    final closeIconColor = Colors.white.withValues(alpha: 0.7);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              Row(
            children: [
              IconButton(
                icon: Icon(Icons.close, color: closeIconColor),
                tooltip: AppLocalizations.of(context)!.interrompreLeTest,
                onPressed: _abortTest,
              ),
              Expanded(
                child: Text(
                  _phase == GlarePhase.haloExposure
                      ? AppLocalizations.of(context)!.expositionEblouissementFormat(_formatTimer(_exposureSecondsLeft))
                      : 'Snellen E — ${AppLocalizations.of(context)!.essaiNumber(_trialIndex + 1, _totalTrials)}',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: headerTextColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              if (_phase == GlarePhase.haloExposure)
                const SizedBox(width: 48)
              else
                const SizedBox(width: 48),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              backgroundColor: Colors.white12,
              valueColor: AlwaysStoppedAnimation(
                isExposure ? const Color(0xFFFFA726) : AppColors.secondary,
              ),
              minHeight: 4,
            ),
          ),
        ],
      ),
      ),
      ),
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
          children: [
            const CircularProgressIndicator(color: AppColors.secondary),
            const SizedBox(height: 20),
            Text(AppLocalizations.of(context)!.calculDeLaRecuperationMaculaire,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(AppLocalizations.of(context)!.analyseCliniqueDuTempsDeRecuperationTr,
              style: const TextStyle(color: AppColors.outlineVariant, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
