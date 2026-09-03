import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/ai/optotype_calculator.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/speech_service.dart';
import '../../../../core/services/voice_alert.dart';
import '../../../../core/widgets/ai_hud_header.dart';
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
  bool _speechReady = false;
  bool _isListening = false;
  String _spokenText = '';
  Timer? _silenceTimer;
  bool _speechFailed = false;
  String? _statusMessage;

  bool _testStarted = false;
  bool _interruptedDuringTest = false;
  bool _cheatWarningVisible = false;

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
          _initSpeech();
        }
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _silenceTimer?.cancel();
    _voiceValidator.dispose();
    VoiceAlert.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final session = ref.read(testSessionProvider);
    if (state == AppLifecycleState.paused) {
      _voiceValidator.cancel();
      setState(() => _isListening = false);
      if (session.currentStatus == TestStatus.inProgress) {
        _interruptedDuringTest = true;
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_interruptedDuringTest) {
        _interruptedDuringTest = false;
        _emitRecadrageWarning();
      }
      if (_speechFailed || !_speechReady) {
        _initSpeech();
      } else if (ref.read(settingsProvider).voiceValidation) {
        _startListening();
      }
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

  Future<void> _initSpeech() async {
    if (!mounted) return;
    setState(() {
      _speechFailed = false;
      _speechReady = false;
      _statusMessage = null;
    });

    final success = await _voiceValidator.initialize(
      onStatusChanged: (status) {
        if (!mounted) return;
        setState(() {
          _isListening = status == SpeechStatus.listening;
        });
      },
      onError: (errorMsg, permanent) {
        if (!mounted) return;
        debugPrint("[AcuityTestScreen] Erreur vocale: $errorMsg (permanent: $permanent)");
        if (permanent ||
            _voiceValidator.status == SpeechStatus.permissionDenied ||
            _voiceValidator.status == SpeechStatus.permissionPermanentlyDenied ||
            _voiceValidator.status == SpeechStatus.engineUnavailable) {
          setState(() {
            _isListening = false;
            _speechFailed = true;
            _statusMessage = errorMsg;
          });
        } else {
          setState(() {
            _isListening = false;
            _spokenText = '';
            _statusMessage = 'Rien entendu. Appuyez sur le micro pour réessayer.';
          });
        }
      },
    );

    if (!mounted) return;
    setState(() {
      _speechReady = success;
      _speechFailed = !success;
      if (!success) {
        _statusMessage = 'Erreur d\'initialisation du micro';
      }
    });

    if (success && ref.read(settingsProvider).voiceValidation) {
      _startListening();
    }
  }

  void _startListening() {
    if (!_speechReady || _speechFailed) return;
    final session = ref.read(testSessionProvider);
    final targetLetter = session.currentLetter;

    setState(() {
      _spokenText = '';
    });

    _voiceValidator.listenForOptotypeResponse(
      targetLetter: targetLetter,
      onResultValidated: (result) {
        if (!mounted) return;
        if (result.recognizedText.isNotEmpty) {
          setState(() => _spokenText = result.recognizedText.toUpperCase());
        }

        if (result.accepted && result.letter != null) {
          _voiceValidator.stop();
          _answer(result.letter!);
        }
      },
    );

    _silenceTimer?.cancel();
    _silenceTimer = Timer(const Duration(seconds: 8), () {
      if (!mounted) return;
      if (_isListening) {
        _voiceValidator.stop();
      }
    });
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

      if (ref.read(settingsProvider).voiceValidation) {
        _startListening();
      }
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
    final progress = (idx + 1) / 10;
    final fontSize = _fontSizeForIndex(idx, contextInfo);

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.surfaceContainerLowest,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxHeight < 550) {
                  return SingleChildScrollView(
                    child: Column(
                      children: [
                        _buildTopBar(context, eyeLabel, progress),
                        _buildInstruction(context, eyeLabel, session.currentEye, settings),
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
                    _buildTopBar(context, eyeLabel, progress),
                    _buildInstruction(context, eyeLabel, session.currentEye, settings),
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

      ],
    );
  }

  double _fontSizeForIndex(int idx, ScreeningContext contextInfo) {
    if (contextInfo.hasPpi && contextInfo.hasDistanceEstimate) {
      final acuity = kEtdrsAcuityProgression[idx.clamp(0, kEtdrsAcuityProgression.length - 1)];
      return OptotypeCalculator.optotypeHeightPixels(
        distanceMm: contextInfo.compensatedDistanceCm * 10,
        acuity: acuity,
        ppi: contextInfo.ppi,
      );
    }
    return _chart[idx.clamp(0, _chart.length - 1)].fontSize;
  }

  Widget _buildTopBar(BuildContext context, String eyeLabel, double progress) {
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
                Text(
                  'Épreuve d\'Acuité Visuelle IA',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.primaryNavy,
                  ),
                ),
              ],
            ),
          ),
        ),
        AiHudHeader(
          currentStepTitle: 'Test Acuité : $eyeLabel',
          progress: progress,
          isCameraOk: true,
          isLightingOk: true,
          isGazeStable: true,
          voiceFeedbackText: 'Prononcez la lettre à haute voix',
        ),
      ],
    );
  }

  Widget _buildInstruction(BuildContext context, String eyeLabel, EyeSide eye,
      AppSettings settings) {
    final otherEye = eye == EyeSide.od ? 'gauche' : 'droit';
    final readHint =
        settings.voiceValidation ? 'Lisez la lettre à haute voix.' : 'Sélectionnez la lettre sur le clavier.';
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
              'Cachez votre œil $otherEye. $readHint',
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
              'Veuillez regarder la lettre au centre de l\'écran.',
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
        final guardReserve = showDistanceGuard ? 44.0 : 0.0;
        final cardSize = math.max(
          80.0,
          math.min(
            220.0,
            math.min(
              constraints.maxWidth - 16,
              math.max(0.0, constraints.maxHeight - guardReserve - 16),
            ),
          ),
        );
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: Container(
                  key: ValueKey('$letter-$session.currentEye-$session.currentLetterIndex'),
                  width: cardSize,
                  height: cardSize,
                  margin: const EdgeInsets.all(8),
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
              if (showDistanceGuard)
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.tertiaryContainer,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.arrow_back, size: 16, color: AppColors.onTertiaryContainer),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Reculez jusqu\'à ${renderCheck.minimumDistanceCm.toStringAsFixed(0)} cm',
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: AppColors.onTertiaryContainer,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAnswerArea(BuildContext context, TestSession session,
      AppSettings settings) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (settings.voiceValidation) ...[
            _buildVoiceIndicator(context),
            const SizedBox(height: 10),
          ],
          Text(AppLocalizations.of(context)!.ouSelectionnezLaLettre,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.onSurfaceVariant.withValues(alpha: 0.6),
                ),
          ),
          const SizedBox(height: 6),
          SizedBox(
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
          ),
        ],
      ),
    );
  }

  Widget _buildVoiceIndicator(BuildContext context) {
    if (_speechFailed) {
      final status = _voiceValidator.status;
      final isPermanentlyDenied = status == SpeechStatus.permissionPermanentlyDenied;
      final isEngineUnavailable = status == SpeechStatus.engineUnavailable;

      final IconData icon = isEngineUnavailable
          ? Icons.subtitles_off_outlined
          : (isPermanentlyDenied ? Icons.settings_applications_rounded : Icons.mic_off_rounded);

      final String bannerText = _statusMessage ??
          (isPermanentlyDenied
              ? 'Micro bloqué dans Android. Appuyez pour ouvrir les Paramètres.'
              : isEngineUnavailable
                  ? 'Moteur vocal Google indisponible. Saisie tactile active.'
                  : 'Micro non disponible. Appuyez pour autoriser.');

      final String badgeText = isPermanentlyDenied
          ? 'PARAMÈTRES'
          : (isEngineUnavailable ? 'CLAVIER MANUEL' : 'RÉESSAYER');

      return GestureDetector(
        onTap: () async {
          if (isPermanentlyDenied) {
            await _voiceValidator.openSettings();
          } else if (isEngineUnavailable) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(AppLocalizations.of(context)!.leServiceDeReconnaissanceVocaleGoogleRecognitionserviceEst,
                ),
                duration: Duration(seconds: 4),
              ),
            );
          } else {
            _initSpeech();
          }
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isPermanentlyDenied
                ? AppColors.tertiaryContainer
                : isEngineUnavailable
                    ? AppColors.surfaceContainerHighest
                    : AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isPermanentlyDenied
                  ? AppColors.onTertiaryContainer.withValues(alpha: 0.4)
                  : AppColors.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: isPermanentlyDenied
                    ? AppColors.onTertiaryContainer
                    : AppColors.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  bannerText,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: isPermanentlyDenied
                            ? AppColors.onTertiaryContainer
                            : AppColors.onSurfaceVariant,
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
                  color: isPermanentlyDenied
                      ? AppColors.primaryNavy
                      : AppColors.primaryNavy.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isPermanentlyDenied ? Colors.white : AppColors.primaryNavy,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: () {
        if (_isListening) {
          // L'utilisateur tape pour arrêter et valider
          setState(() => _isListening = false);
          _voiceValidator.stop();
        } else {
          // L'utilisateur tape pour commencer l'enregistrement
          setState(() {
            _isListening = true; // Mise à jour immédiate de l'UI
            _spokenText = '';
          });
          _startListening();
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: _isListening
              ? AppColors.secondary.withValues(alpha: 0.12)
              : AppColors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(9999),
          border: Border.all(
            color: _isListening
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
                color: _isListening
                    ? AppColors.secondary.withValues(alpha: 0.2)
                    : AppColors.surfaceContainer,
              ),
              child: Icon(
                Icons.mic,
                size: 22,
                color: _isListening
                    ? AppColors.secondary
                    : AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              _isListening
                  ? (_spokenText.isEmpty
                      ? AppLocalizations.of(context)!.jeVousEcoute
                      : '« $_spokenText »')
                  : AppLocalizations.of(context)!.appuyezPourParler,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: _isListening
                        ? AppColors.secondary
                        : AppColors.onSurfaceVariant,
                    fontWeight: _isListening ? FontWeight.w500 : FontWeight.w400,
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
