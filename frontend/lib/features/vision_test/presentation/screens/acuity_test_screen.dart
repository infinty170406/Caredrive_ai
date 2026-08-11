import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/ai/optotype_calculator.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/guided_tour_provider.dart';
import '../../../../core/services/letter_recognizer.dart';
import '../../../../core/services/speech_service.dart';
import '../../../../core/services/voice_alert.dart';
import '../../../../core/widgets/ai_hud_header.dart';
import '../../../../core/widgets/interactive_app_tutorial_overlay.dart';
import '../../../../core/widgets/page_tutorial_overlay.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../../domain/entities/clinical_test_models.dart';
import '../../domain/entities/test_entities.dart';
import '../../domain/entities/vision_thresholds.dart';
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

  final _speechService = SpeechService();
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
        await VoiceAlert.speak('Test d\'acuité visuelle. Cachez votre œil gauche et lisez les lettres affichées.');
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
    _speechService.dispose();
    VoiceAlert.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final session = ref.read(testSessionProvider);
    if (state == AppLifecycleState.paused) {
      _speechService.cancelListening();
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

    final success = await _speechService.initialize(
      onResult: (recognizedWords, isFinal) {
        if (!mounted) return;
        final words = recognizedWords.trim();
        if (words.isNotEmpty) {
          setState(() => _spokenText = words.toUpperCase());
        }

        final letter = LetterRecognizer.recognize(words);
        if (letter != null) {
          _stopListening();
          _answer(letter);
          return;
        }

        if (isFinal) {
          _stopListening();
          Future.delayed(const Duration(milliseconds: 300), () {
            if (mounted && !_speechFailed && _testStarted) {
              _startListening();
            }
          });
        }
      },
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
            _speechService.status == SpeechStatus.permissionDenied ||
            _speechService.status == SpeechStatus.permissionPermanentlyDenied ||
            _speechService.status == SpeechStatus.engineUnavailable) {
          setState(() {
            _speechFailed = true;
            _statusMessage = errorMsg;
          });
        } else {
          setState(() {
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
        _statusMessage = _speechService.lastErrorMsg ?? 'Erreur d\'initialisation du micro';
      }
    });

    if (success && ref.read(settingsProvider).voiceValidation) {
      _startListening();
    }
  }

  void _startListening() {
    if (!_speechReady || _speechFailed) return;
    setState(() {
      _spokenText = '';
    });

    _speechService.startListening(
      listenFor: const Duration(seconds: 15),
      pauseFor: const Duration(seconds: 3),
    );

    _silenceTimer?.cancel();
    _silenceTimer = Timer(const Duration(seconds: 8), () {
      if (!mounted) return;
      if (_isListening) {
        _speechService.stopListening();
      }
    });
  }

  void _stopListening() {
    _silenceTimer?.cancel();
    _speechService.stopListening();
    if (mounted) {
      setState(() => _isListening = false);
    }
  }

  void _answer(String letter) {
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
    final tourState = ref.watch(guidedTourProvider);
    final isTourActive = tourState.isActive && tourState.stage == TourStage.acuityTest;

    final eyeLabel = _eyeLabel(session.currentEye);
    final letter = session.currentLetter;
    final idx = session.currentLetterIndex;
    final progress = (idx + 1) / 10;
    final fontSize = _fontSizeForIndex(idx, contextInfo);

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.surfaceContainerLowest,
          body: SafeArea(
            child: Column(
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
            ),
          ),
        ),

        if (isTourActive)
          PageTutorialOverlay(
            pageTitle: 'Tutoriel — Test Acuité',
            steps: const [
              TutorialStepInfo(
                title: 'Optotype Snellen LogMAR',
                description:
                    'L\'écran présente un symbole ou une lettre de taille adaptée à la distance pour évaluer la vision.',
                icon: Icons.visibility_rounded,
                targetAlignment: Alignment(0, -0.2),
                targetHeightRatio: 0.3,
              ),
              TutorialStepInfo(
                title: 'Validation Vocale ou Clavier',
                description:
                    'Dites la lettre à haute voix (reconnaissance vocale active) ou appuyez sur le pavé tactile.',
                icon: Icons.mic_rounded,
                targetAlignment: Alignment(0, 0.6),
                targetHeightRatio: 0.28,
              ),
            ],
            onComplete: () {
              ref.read(guidedTourProvider.notifier).advanceFromAcuityTest(context);
            },
            onSkipAll: () {
              ref.read(guidedTourProvider.notifier).stopTour();
            },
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
                const Text(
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
          Icon(Icons.visibility_off, size: 18, color: AppColors.onTertiaryContainer),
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
          Text(
            'Ou sélectionnez la lettre :',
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
                      style: TextStyle(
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
      final status = _speechService.status;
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
            await _speechService.openSettings();
          } else if (isEngineUnavailable) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Le service de reconnaissance vocale Google (RecognitionService) est absent ou nécessite une mise à jour sur cet appareil. Utilisez le clavier visuel ci-dessous.',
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
          _speechService.cancelListening();
          setState(() => _isListening = false);
        } else {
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
                      ? 'Je vous écoute...'
                      : '« $_spokenText »')
                  : 'Appuyez pour parler',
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

  String _eyeLabel(EyeSide eye) {
    switch (eye) {
      case EyeSide.od:
        return 'Œil Droit (OD) — cachez l\'œil gauche';
      case EyeSide.og:
        return 'Œil Gauche (OG) — cachez l\'œil droit';
    }
  }
}

class _ChartLine {
  final String snellen;
  final double fontSize;
  const _ChartLine(this.snellen, this.fontSize);
}
