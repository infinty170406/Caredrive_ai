import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/ai/optotype_calculator.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/voice_alert.dart';
import '../../../../core/widgets/ai_hud_header.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../../domain/entities/clinical_test_models.dart';
import '../../domain/entities/test_entities.dart';
import '../../domain/entities/vision_thresholds.dart';
import '../../domain/services/acuity_voice_validator.dart';
import '../providers/screening_context_provider.dart';
import '../providers/test_session_provider.dart';
import '../widgets/snellen_e_widget.dart';
/// Écran de test d'acuité visuelle — un œil après l'autre.
class AcuityTestScreen extends ConsumerStatefulWidget {
  const AcuityTestScreen({super.key});

  @override
  ConsumerState<AcuityTestScreen> createState() => _AcuityTestScreenState();
}

class _AcuityTestScreenState extends ConsumerState<AcuityTestScreen>
    with WidgetsBindingObserver {
  static const _chart = [
    _ChartLine('20/200', 120.0),
    _ChartLine('20/160', 100.0),
    _ChartLine('20/125', 84.0),
    _ChartLine('20/100', 68.0),
    _ChartLine('20/80', 56.0),
    _ChartLine('20/63', 46.0),
    _ChartLine('20/50', 38.0),
    _ChartLine('20/40', 30.0),
    _ChartLine('20/32', 24.0),
    _ChartLine('20/20', 18.0),
  ];

  static const _etdrsLetters = [
    'C',
    'D',
    'H',
    'K',
    'N',
    'O',
    'R',
    'S',
    'V',
    'Z',
  ];

  final _voiceValidator = AcuityVoiceValidator();
  bool _voiceAvailable = false;
  bool _isListening = false;
  bool _isTranscribing = false;
  String _spokenText = '';
  String? _statusMessage;

  bool _testStarted = false;
  bool _interruptedDuringTest = false;
  bool _cheatWarningVisible = false;
  bool _ogTransitionConfirmed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!_testStarted) {
        ref.read(testSessionProvider.notifier).startAcuityTest();
        _testStarted = true;
        await VoiceAlert.speak(
          AppLocalizations.of(context)!.acuityTestVoiceInstruction1,
          languageCode: Localizations.localeOf(context).languageCode,
        );
        if (mounted) {
          _initVoiceCapture();
        }
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cheatWarningTimer?.cancel();
    _voiceValidator.dispose();
    VoiceAlert.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final session = ref.read(testSessionProvider);
    if (state == AppLifecycleState.paused) {
      _voiceValidator.cancel();
      setState(() {
        _isListening = false;
        _isTranscribing = false;
      });
      if (session.currentStatus == TestStatus.inProgress) {
        _interruptedDuringTest = true;
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_interruptedDuringTest) {
        _interruptedDuringTest = false;
        _emitRecadrageWarning();
      }
      if (!_voiceAvailable) _initVoiceCapture();
    }
  }

  void _emitRecadrageWarning() {
    ref.read(testSessionProvider.notifier).recordCheatWarning();
    VoiceAlert.recadrage();
    setState(() => _cheatWarningVisible = true);
    _cheatWarningTimer?.cancel();
    _cheatWarningTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) setState(() => _cheatWarningVisible = false);
    });
  }

  Timer? _cheatWarningTimer;

  Future<void> _initVoiceCapture() async {
    if (!mounted) return;
    setState(() {
      _statusMessage = null;
    });

    final success = await _voiceValidator.initialize();

    if (!mounted) return;
    setState(() {
      _voiceAvailable = success;
      if (!success) {
        _statusMessage = 'Microphone non disponible. Autorisez-le puis réessayez.';
      }
    });
  }

  void _startVoiceCapture() {
    if (!_voiceAvailable || _isListening || _isTranscribing) return;
    setState(() {
      _spokenText = '';
      _statusMessage = null;
    });

    unawaited(_voiceValidator.captureSingleLetter(
      onRecordingStarted: () {
        if (mounted) setState(() => _isListening = true);
      },
      onProcessingStarted: () {
        if (mounted) {
          setState(() {
            _isListening = false;
            _isTranscribing = true;
            _statusMessage = 'Analyse de votre réponse…';
          });
        }
      },
      onResult: (result) {
        if (!mounted) return;
        setState(() {
          _isListening = false;
          _isTranscribing = false;
          _spokenText = result.recognizedText.toUpperCase();
          _statusMessage = result.accepted ? null : result.reason;
        });

        if (result.accepted && result.letter != null) {
          _answer(result.letter!);
        }
      },
      onError: (message) {
        if (mounted) {
          setState(() {
            _isListening = false;
            _isTranscribing = false;
            _statusMessage = message;
          });
        }
      },
    ));
  }


  bool _answerInProgress = false;

  void _answer(String letter) {
    if (_answerInProgress) return;
    _answerInProgress = true;

    final session = ref.read(testSessionProvider);
    final correctLetter = session.currentLetter;
    final correct = letter.toUpperCase() == correctLetter.toUpperCase();
    ref.read(testSessionProvider.notifier).answerLetter(letter, correct);
    if (ref.read(settingsProvider).soundOn) {
      SystemSound.play(SystemSoundType.click);
      HapticFeedback.mediumImpact();
    }
    _spokenText = '';

    final sessionAfter = ref.read(testSessionProvider);
    if (sessionAfter.currentEye == EyeSide.og && !_ogTransitionConfirmed && mounted) {
      final l10n = AppLocalizations.of(context);
      if (l10n != null) {
        VoiceAlert.speak(
          '${l10n.testOeilDroitTermine}. ${l10n.transitionConsigneOeilGauche}',
          languageCode: Localizations.localeOf(context).languageCode,
        );
      }
    }

    _checkNavigation();
  }

  void _checkNavigation() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final session = ref.read(testSessionProvider);

      if (session.isLowVision) {
        context.go('/test-basse-vision');
        return;
      }

      if (session.currentTest == TestType.nearVision) {
        context.go('/test-vision-proche');
        return;
      }

      if (session.currentTest == TestType.glare) {
        context.go('/test-eblouissement');
        return;
      }

      _answerInProgress = false;

    });
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(testSessionProvider);
    final contextInfo = ref.watch(screeningContextProvider);
    final settings = ref.watch(settingsProvider);

    final eyeLabel = _eyeLabel(context, session.currentEye);
    final letter = session.currentLetter;
    final idx = session.currentLetterIndex;
    // Progression sur le nombre total d'optotypes (30 = 10 niveaux × 3 essais)
    const totalOptotypes = kTotalOptotypesPerEye;
    final progress = (idx + 1) / totalOptotypes;
    final fontSize = _fontSizeForIndex(idx, contextInfo);

    final showEyeTransition = session.currentEye == EyeSide.og &&
        session.letterTestsOD.isNotEmpty &&
        !_ogTransitionConfirmed;

    final isTumblingE = ['↑', '↓', '←', '→'].contains(letter);

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final key = event.logicalKey;

        if (showEyeTransition) {
          if (key == LogicalKeyboardKey.enter ||
              key == LogicalKeyboardKey.space) {
            setState(() => _ogTransitionConfirmed = true);
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        }

        if (isTumblingE) {
          if (key == LogicalKeyboardKey.arrowUp) {
            _answer('↑');
            return KeyEventResult.handled;
          }
          if (key == LogicalKeyboardKey.arrowDown) {
            _answer('↓');
            return KeyEventResult.handled;
          }
          if (key == LogicalKeyboardKey.arrowLeft) {
            _answer('←');
            return KeyEventResult.handled;
          }
          if (key == LogicalKeyboardKey.arrowRight) {
            _answer('→');
            return KeyEventResult.handled;
          }
        } else {
          final char = event.character?.toUpperCase();
          if (char != null && _etdrsLetters.contains(char)) {
            _answer(char);
            return KeyEventResult.handled;
          }
        }

        return KeyEventResult.ignored;
      },
      child: Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.surfaceContainerLowest,
          body: SafeArea(
            child: DesktopCenteredContent(
              maxWidth: 900,
              child: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxHeight < 680) {
                  return SingleChildScrollView(
                    child: Column(
                      children: [
                        _buildTopBar(
                          context,
                          eyeLabel,
                          progress,
                          isTumblingE: ['↑', '↓', '←', '→'].contains(letter),
                        ),
                        _buildInstruction(
                          context,
                          eyeLabel,
                          session.currentEye,
                          settings,
                          isTumblingE: ['↑', '↓', '←', '→'].contains(letter),
                        ),
                        if (_cheatWarningVisible) _buildCheatWarningBanner(context),
                        SizedBox(
                          height: 250,
                          child: _buildOptotypeCard(
                            context,
                            letter,
                            session,
                            fontSize,
                            contextInfo,
                            settings,
                          ),
                        ),
                        _buildAnswerArea(context, session, settings),
                      ],
                    ),
                  );
                }
                
                return Column(
                  children: [
                    _buildTopBar(
                      context,
                      eyeLabel,
                      progress,
                      isTumblingE: ['↑', '↓', '←', '→'].contains(letter),
                    ),
                    _buildInstruction(
                      context,
                      eyeLabel,
                      session.currentEye,
                      settings,
                      isTumblingE: ['↑', '↓', '←', '→'].contains(letter),
                    ),
                    if (_cheatWarningVisible) _buildCheatWarningBanner(context),
                    Expanded(
                      child: _buildOptotypeCard(
                        context,
                        letter,
                        session,
                        fontSize,
                        contextInfo,
                        settings,
                      ),
                    ),
                    _buildAnswerArea(context, session, settings),
                  ],
                );
              },
            ),
            ),
          ),
        ),
        if (showEyeTransition)
          _buildEyeTransitionOverlay(context, session),
      ],
      ),
    );
  }

  Widget _buildEyeTransitionOverlay(BuildContext context, TestSession session) {
    final l10n = AppLocalizations.of(context)!;
    final odCorrect = session.letterTestsOD.where((t) => t.isCorrect).length;

    return Container(
      color: Colors.black.withValues(alpha: 0.82),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          elevation: 8,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.swap_horiz_rounded,
                  size: 38,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.testOeilDroitTermine,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryNavy,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  l10n.scoreOeilDroitEnregistre(odCorrect),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primaryNavy.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primaryNavy.withValues(alpha: 0.15)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.visibility_off_rounded,
                      size: 32,
                      color: AppColors.primaryNavy,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        l10n.transitionConsigneOeilGauche,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryNavy,
                          height: 1.3,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.volume_up_rounded, color: AppColors.primaryNavy, size: 24),
                      tooltip: l10n.reecouterLaConsigne,
                      onPressed: () {
                        VoiceAlert.speak(
                          '${l10n.testOeilDroitTermine}. ${l10n.transitionConsigneOeilGauche}',
                          languageCode: Localizations.localeOf(context).languageCode,
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton.icon(
                  key: const Key('btn_confirm_eye_transition'),
                  onPressed: () {
                    setState(() {
                      _ogTransitionConfirmed = true;
                    });
                  },
                  icon: const Icon(Icons.play_arrow_rounded, size: 28),
                  label: Text(
                    l10n.jeSuisPretOeilGauche,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryNavy,
                    foregroundColor: Colors.white,
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  double _fontSizeForIndex(int idx, ScreeningContext contextInfo) {
    // Mapper l'index global (0-29) au niveau d'acuité (0-9)
    // Chaque niveau a 3 essais
    final levelIdx = (idx / kTrialsPerAcuityLevel).floor().clamp(0, kEtdrsAcuityProgression.length - 1);
    
    if (contextInfo.hasPpi && contextInfo.hasDistanceEstimate) {
      final acuity = kEtdrsAcuityProgression[levelIdx];
      return OptotypeCalculator.optotypeHeightPixels(
        distanceMm: contextInfo.compensatedDistanceCm * 10,
        acuity: acuity,
        ppi: contextInfo.ppi,
      );
    }
    return _chart[levelIdx.clamp(0, _chart.length - 1)].fontSize;
  }

  Widget _buildTopBar(BuildContext context, String eyeLabel, double progress, {bool isTumblingE = false}) {
    return Column(
      children: [
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.close, size: 22, color: AppColors.textMain),
                  onPressed: () => context.go('/dashboard'),
                ),
                Expanded(
                  child: Text(
                    AppLocalizations.of(context)!.epreuveAcuiteVisuelleIa,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.primaryNavy,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        AiHudHeader(
          currentStepTitle: AppLocalizations.of(context)!.testAcuiteFormat(eyeLabel),
          progress: progress,
          isCameraOk: true,
          isLightingOk: true,
          isGazeStable: true,
          voiceFeedbackText: isTumblingE
              ? AppLocalizations.of(context)!.indiquezOrientationE
              : AppLocalizations.of(context)!.prononcezLaLettreAHauteVoix,
        ),
      ],
    );
  }

  Widget _buildInstruction(BuildContext context, String eyeLabel, EyeSide eye,
      AppSettings settings, {bool isTumblingE = false}) {
    final otherEye = eye == EyeSide.od 
        ? AppLocalizations.of(context)!.oeilGaucheLabel.toLowerCase() 
        : AppLocalizations.of(context)!.oeilDroitLabel.toLowerCase();
    final readHint = isTumblingE
        ? AppLocalizations.of(context)!.indiquezOrientationE
        : (settings.voiceValidation
            ? AppLocalizations.of(context)!.prononcezLaLettreAHauteVoix
            : AppLocalizations.of(context)!.ouSelectionnezLaLettre);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.secondary.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline,
              size: 18, color: AppColors.secondary.withValues(alpha: 0.8)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              AppLocalizations.of(context)!.cachezVotreOeilEtLisez(otherEye, readHint),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 13,
                  ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.volume_up_rounded, color: AppColors.primaryNavy, size: 20),
            tooltip: AppLocalizations.of(context)!.reecouterLaConsigne,
            onPressed: () {
              VoiceAlert.speak(AppLocalizations.of(context)!.cachezVotreOeilEtLisez(otherEye, readHint), languageCode: Localizations.localeOf(context).languageCode);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCheatWarningBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.tertiaryContainer,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.onTertiaryContainer),
      ),
      child: Row(
        children: [
          const Icon(Icons.visibility_off, size: 18, color: AppColors.onTertiaryContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              AppLocalizations.of(context)!.veuillezRegarderLaLettreAuCentre,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.onTertiaryContainer,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptotypeCard(BuildContext context, String letter,
      TestSession session, double fontSize, ScreeningContext contextInfo,
      AppSettings settings) {
    final renderCheck = contextInfo.hasPpi && contextInfo.hasDistanceEstimate
        ? OptotypeCalculator.checkRender(
            distanceCm: contextInfo.compensatedDistanceCm,
            acuity: kEtdrsAcuityProgression[session.currentLetterIndex
                .clamp(0, kEtdrsAcuityProgression.length - 1)],
            ppi: contextInfo.ppi,
          )
        : null;

    final showDistanceGuard = settings.checkDistanceOnStartup &&
        renderCheck != null &&
        !renderCheck.isRenderable;

    return LayoutBuilder(
      builder: (context, constraints) {
        final guardReserve = showDistanceGuard ? 56.0 : 0.0;
        final availableH = math.max(60.0, constraints.maxHeight - guardReserve - 16);
        final cardSize = math.max(
          60.0,
          math.min(
            220.0,
            math.min(
              constraints.maxWidth - 16,
              availableH,
            ),
          ),
        );
        return Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  child: Container(
                    key: ValueKey('$letter-${session.currentEye.name}-${session.currentLetterIndex}'),
                    width: cardSize,
                    height: cardSize,
                    margin: const EdgeInsets.all(8),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.outlineVariant.withValues(alpha: 0.3),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: ['↑', '↓', '←', '→'].contains(letter)
                            ? SnellenEWidget(
                                size: fontSize,
                                orientation: SnellenEOrientation.fromDirection(letter),
                                color: AppColors.onSurface,
                              )
                            : Text(
                                letter,
                                style: TextStyle(
                                  fontSize: fontSize,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.onSurface,
                                  fontFamily: 'Courier Prime',
                                  letterSpacing: 0,
                                  height: 1.0,
                                ),
                                textAlign: TextAlign.center,
                              ),
                      ),
                    ),
                  ),
                ),
                if (showDistanceGuard)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: math.max(200.0, constraints.maxWidth - 32),
                    ),
                    child: Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.tertiaryContainer,
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.arrow_back,
                              size: 16, color: AppColors.onTertiaryContainer),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              AppLocalizations.of(context)!.reculezJusquaCm(
                                renderCheck.minimumDistanceCm.toStringAsFixed(0),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    color: AppColors.onTertiaryContainer,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAnswerArea(BuildContext context, TestSession session,
      AppSettings settings) {
    final isTumblingE = ['↑', '↓', '←', '→'].contains(session.currentLetter);
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (settings.voiceValidation) ...[
            _buildVoiceIndicator(context),
            const SizedBox(height: 10),
          ],
          Text(
            isTumblingE ? l10n.indiquezOrientationE : l10n.ouSelectionnezLaLettre,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 10),
          if (isTumblingE)
            _buildTumblingEControls(context)
          else
            _buildSloanLetterControls(),
        ],
      ),
    );
  }

  Widget _buildTumblingEControls(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: _buildDirectionButton(
                context: context,
                direction: '↑',
                label: l10n.directionHaut,
                icon: Icons.arrow_upward_rounded,
                key: const Key('btn_direction_haut'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildDirectionButton(
                context: context,
                direction: '↓',
                label: l10n.directionBas,
                icon: Icons.arrow_downward_rounded,
                key: const Key('btn_direction_bas'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildDirectionButton(
                context: context,
                direction: '←',
                label: l10n.directionGauche,
                icon: Icons.arrow_back_rounded,
                key: const Key('btn_direction_gauche'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildDirectionButton(
                context: context,
                direction: '→',
                label: l10n.directionDroite,
                icon: Icons.arrow_forward_rounded,
                key: const Key('btn_direction_droite'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDirectionButton({
    required BuildContext context,
    required String direction,
    required String label,
    required IconData icon,
    required Key key,
  }) {
    return SizedBox(
      height: 60,
      child: ElevatedButton(
        key: key,
        onPressed: () => _answer(direction),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.primaryNavy,
          elevation: 2,
          shadowColor: Colors.black.withValues(alpha: 0.1),
          side: const BorderSide(color: AppColors.primaryNavy, width: 2.0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 24, color: AppColors.primaryNavy),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                  color: AppColors.primaryNavy,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSloanLetterControls() {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        alignment: WrapAlignment.center,
        children: _etdrsLetters.map((l) {
          return SizedBox(
            width: 52,
            height: 44,
            child: OutlinedButton(
              onPressed: () => _answer(l),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.onSurfaceVariant,
                side: BorderSide(
                  color: AppColors.outlineVariant.withValues(alpha: 0.4),
                ),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                l,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Courier Prime',
                  color: AppColors.onSurface,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildVoiceIndicator(BuildContext context) {
    if (!_voiceAvailable) {
      return GestureDetector(
        onTap: () async {
          await _voiceValidator.openSettings();
          if (mounted) _initVoiceCapture();
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.tertiaryContainer,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.onTertiaryContainer.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.mic_off_rounded, size: 20, color: AppColors.onTertiaryContainer),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _statusMessage ?? 'Microphone non disponible. Appuyez pour ouvrir les paramètres.',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.onTertiaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primaryNavy,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text('PARAMÈTRES', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: () {
        _startVoiceCapture();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: (_isListening || _isTranscribing)
              ? AppColors.secondary.withValues(alpha: 0.12)
              : AppColors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(9999),
          border: Border.all(
            color: (_isListening || _isTranscribing)
                ? AppColors.secondary.withValues(alpha: 0.5)
                : AppColors.outlineVariant.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (_isListening || _isTranscribing)
                    ? AppColors.secondary.withValues(alpha: 0.2)
                    : AppColors.surfaceContainer,
              ),
              child: Icon(
                _isTranscribing ? Icons.hourglass_top_rounded : Icons.mic,
                size: 22,
                color: (_isListening || _isTranscribing)
                    ? AppColors.secondary
                    : AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                _isTranscribing
                    ? (_statusMessage ?? 'Analyse de votre réponse…')
                    : _isListening
                        ? 'Enregistrement en cours…'
                        : _statusMessage ?? (_spokenText.isNotEmpty ? 'Entendu : $_spokenText' : AppLocalizations.of(context)!.appuyezPourParler),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: (_isListening || _isTranscribing)
                          ? AppColors.secondary
                          : AppColors.onSurfaceVariant,
                      fontWeight: (_isListening || _isTranscribing) ? FontWeight.w500 : FontWeight.w400,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _eyeLabel(BuildContext context, EyeSide eye) {
    switch (eye) {
      case EyeSide.od:
        return AppLocalizations.of(context)!.oeilDroitOdCachezLoeilGauche;
      case EyeSide.og:
        return AppLocalizations.of(context)!.oeilGaucheOgCachezLoeilDroit;
    }
  }
}

class _ChartLine {
  final String snellen;
  final double fontSize;
  const _ChartLine(this.snellen, this.fontSize);
}
