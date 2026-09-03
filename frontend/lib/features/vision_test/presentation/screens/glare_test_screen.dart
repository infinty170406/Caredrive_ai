import 'package:caredrive_ai/l10n/app_localizations.dart';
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
import '../widgets/dynamic_glare_effect_widget.dart';
import '../widgets/glare_stimulus.dart';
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
  const GlareTestScreen({super.key});

  @override
  ConsumerState<GlareTestScreen> createState() => _GlareTestScreenState();
}

class _GlareTestScreenState extends ConsumerState<GlareTestScreen>
    with WidgetsBindingObserver {
  final GlareEngine _glareEngine = GlareEngine();
  final SnellenEngine _snellenEngine = SnellenEngine();
  final ScreenBrightnessService _brightnessService = DefaultScreenBrightnessService();
  final GlobalKey<DynamicGlareEffectWidgetState> _glareEffectKey = GlobalKey();

  static const int _totalTrials = 1;
  int _trialIndex = 0;

  GlarePhase _phase = GlarePhase.instruction;

  // Timers et exposition
  Timer? _exposureTimer;
  int _exposureSecondsLeft = 40; // 40s d'exposition par stimulus éblouissant
  static const int _totalExposureDuration = 40;

  DateTime? _exposureStartTime;
  DateTime? _recoveryChronoStart;

  // Cible Snellen et réponses
  SnellenEOrientation _currentOrientation = SnellenEOrientation.right;
  bool? _lastCorrect;
  double _lastRecoverySeconds = 0.0;
  final List<GlareTrialResult> _trialsResults = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showInstructionModal();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopAndRestoreAllSync();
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

  void _stopAndRestoreAllSync() {
    _exposureTimer?.cancel();
    _glareEffectKey.currentState?.stopEffect();
    _brightnessService.resetBrightness();
  }

  Future<void> _interruptTestImmediate() async {
    _exposureTimer?.cancel();
    _glareEffectKey.currentState?.stopEffect();
    await _brightnessService.resetBrightness();
  }

  void _showInstructionModal() {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => TestInstructionDialog(
        title: l10n.resistanceALeblouissementTitle,
        description:
            'Évaluation clinique de la rémanence visuelle et de la récupération maculaire (TR) après exposition au stimulus éblouissant.',
        icon: Icons.wb_sunny_rounded,
        bulletPoints: const [
          'Fixez la croix rouge au centre du stimulus visuel',
          'Le stimulus subira des variations de luminance, flashs, inversions N/B et séparations RGB',
          'Dès l\'extinction complète de l\'éblouissement, lisez l\'orientation du E de Snellen',
          'Appuyez le plus rapidement possible sur la flèche correspondante sur le pavé tactile',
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
    _exposureStartTime = DateTime.now();

    setState(() {
      _phase = GlarePhase.haloExposure;
    });

    await _brightnessService.setMaxBrightness();
    VoiceAlert.speak(
      AppLocalizations.of(context)!.glareTestVoiceInstruction1,
      languageCode: Localizations.localeOf(context).languageCode,
    );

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
    _glareEffectKey.currentState?.stopEffect();
    await _brightnessService.resetBrightness();

    if (!mounted) return;
    setState(() {
      _phase = GlarePhase.optotypeDisplay;
      _recoveryChronoStart = DateTime.now(); // Le chrono démarre à l'extinction
    });

    VoiceAlert.speak(
      AppLocalizations.of(context)!.glareTestVoiceInstruction2,
      languageCode: Localizations.localeOf(context).languageCode,
    );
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
      exposureDurationMs: _totalExposureDuration * 1000.0,
      flashDurationMs: 1400.0,
      flashFrequencyHz: 1.8,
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
    final media = MediaQuery.of(context);
    final responsiveStimulusSize = 28.0;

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
                  // 1. Phase d'exposition Éblouissement dynamique unifié (Stimulus + Effets)
                  if (_phase == GlarePhase.haloExposure)
                    DynamicGlareEffectWidget(
                      key: _glareEffectKey,
                      stimulusSize: responsiveStimulusSize,
                      customStimulus: GlareStimulus(
                        size: responsiveStimulusSize,
                        strokeWidth: 2.0,
                        primaryColor: Colors.white,
                        accentColor: Colors.redAccent,
                      ),
                      config: const GlareAnimationConfig(
                        cycleDuration: Duration(milliseconds: 50),
                        flashFrequencyHz: 20.0,
                        maxFlashIntensity: 1.0,
                      ),
                    ),

                  // Consigne centrale d'exposition au bas
                  if (_phase == GlarePhase.haloExposure)
                    Positioned(
                      bottom: 24,
                      left: 16,
                      right: 16,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.center_focus_strong, color: Colors.white, size: 20),
                              SizedBox(width: 8),
                              Flexible(
                                child: Text(AppLocalizations.of(context)!.fixezLaCroixRougeCentrale,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    letterSpacing: 1.1,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ),
                            ],
                          ),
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
                tooltip: AppLocalizations.of(context)!.interrompreLeTest,
                onPressed: _abortTest,
              ),
              Expanded(
                child: Text(
                  _phase == GlarePhase.haloExposure
                      ? 'Exposition Éblouissement — ${_formatTimer(_exposureSecondsLeft)}'
                      : 'Test Snellen E — Essai ${_trialIndex + 1}/$_totalTrials',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              if (_phase == GlarePhase.haloExposure)
                TextButton(
                  onPressed: _endExposureAndShowOptotype,
                  child: Text(AppLocalizations.of(context)!.passer, style: TextStyle(color: AppColors.secondary)),
                )
              else
                const SizedBox(width: 48),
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
            CircularProgressIndicator(color: AppColors.secondary),
            SizedBox(height: 20),
            Text(AppLocalizations.of(context)!.calculDeLaRecuperationMaculaire,
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(AppLocalizations.of(context)!.analyseCliniqueDuTempsDeRecuperationTr,
              style: TextStyle(color: AppColors.outlineVariant, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
