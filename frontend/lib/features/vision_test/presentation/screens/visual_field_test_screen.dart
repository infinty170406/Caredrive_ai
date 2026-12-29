import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/voice_alert.dart';
import '../../domain/entities/clinical_test_models.dart';
import '../../domain/entities/test_entities.dart';
import '../../domain/services/eye_tracking_service.dart';
import '../../domain/services/stimulus_generator.dart';
import '../../domain/services/visual_field_engine.dart';
import '../providers/test_session_provider.dart';
import '../providers/screening_context_provider.dart';
import '../widgets/test_instruction_dialog.dart';
/// Dépistage du champ visuel clinique selon le protocole Melbourne Rapid Fields.
class VisualFieldTestScreen extends ConsumerStatefulWidget {
  const VisualFieldTestScreen({super.key});

  @override
  ConsumerState<VisualFieldTestScreen> createState() =>
      _VisualFieldTestScreenState();
}

class _VisualFieldTestScreenState extends ConsumerState<VisualFieldTestScreen> {
  VisualFieldEngine? _engine;
  // Utilise RealEyeTrackingService pour vraie détection de fixation
  // useRealCamera = false par défaut pour compatibilité ; mettre à true avec MediaPipe
  final EyeTrackingService _eyeTracker = RealEyeTrackingService(useRealCamera: false);

  // Phases du test
  VisualFieldPhase _phase = VisualFieldPhase.calibration;

  // Sélection d'œil et suivi du coin
  EyeSide _currentEye = EyeSide.od;
  int _cornerIndex = 0;
  final List<String> _corners = VisualFieldEngine.cornerSequence; // 4 corners: haut_gauche, bas_droite, haut_droite, bas_gauche

  // Stimuli et enregistrements
  List<StimulusConfig> _currentSequence = [];
  int _stimulusIndex = 0;
  StimulusConfig? _activeStimulus;
  bool _stimulusVisible = false;
  DateTime? _stimulusAppearedAt;
  bool _respondedToCurrent = false;

  final List<VisualFieldGridPoint> _recordedPoints = [];
  int _fixationLosses = 0; // Maintenant mutable, incrémenté via eye tracker
  int _repeatCountThisCorner = 0;
  static const int maxRepeatsPerCorner = 1;

  Timer? _stimulusTimer;
  Timer? _interStimulusTimer;
  Timer? _postStimulusTimer;
  StreamSubscription<bool>? _fixationSubscription;

  @override
  void initState() {
    super.initState();
    _eyeTracker.initialize();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showInstructionModal();
    });
  }

  @override
  void dispose() {
    _stimulusTimer?.cancel();
    _interStimulusTimer?.cancel();
    _postStimulusTimer?.cancel();
    _fixationSubscription?.cancel();
    _eyeTracker.dispose();
    super.dispose();
  }

  void _showInstructionModal() {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => TestInstructionDialog(
        title: l10n.testChampVisuelMrf,
        description: l10n.protocoleCliniqueChampVisuel,
        icon: Icons.grid_view_rounded,
        bulletPoints: [
          l10n.fixezUniquementLaCroix,
          l10n.appuyezImmediatementPointLumineux,
          l10n.certainsEssaisSansStimulus,
          l10n.protocoleRepete4Coins,
        ],
        onStart: () {
          setState(() {
            _phase = VisualFieldPhase.eyeSelection;
          });
        },
      ),
    );
  }

  void _startCornerTest(String corner) {
    // Calculer la position de la croix de fixation en coordonnées normalisées [-1, 1]
    final fixationPos = _getFixationTargetPosition(corner);
    if (_eyeTracker is RealEyeTrackingService) {
      (_eyeTracker as RealEyeTrackingService).setFixationTarget(fixationPos);
    }
    
    _eyeTracker.startTracking();
    _fixationLosses = 0; // Reset pour ce coin
    _repeatCountThisCorner = 0; // Reset des répétitions pour ce coin
    
    // Écouter le flux de fixation pour détecter les pertes
    _fixationSubscription?.cancel();
    _fixationSubscription = _eyeTracker.fixationStream.listen((isFixed) {
      if (!isFixed && mounted) {
        setState(() {
          _fixationLosses++;
        });
      }
    });

    _currentSequence = _engine!.prepareCornerSequence(
      corner: corner,
      existingPoints: _recordedPoints,
      gridColumns: 2,
      gridRows: 2,
    );
    _stimulusIndex = 0;

    setState(() {
      _phase = VisualFieldPhase.testing;
    });

    VoiceAlert.speak(AppLocalizations.of(context)!.fixezLaCroixRougeEn(_cornerLabel(corner, AppLocalizations.of(context)!)), languageCode: Localizations.localeOf(context).languageCode);
    _scheduleNextStimulus();
  }

  void _scheduleNextStimulus() {
    if (_stimulusIndex >= _currentSequence.length) {
      _onCornerCompleted();
      return;
    }

    final config = _currentSequence[_stimulusIndex];
    _interStimulusTimer?.cancel();
    _interStimulusTimer = Timer(Duration(milliseconds: config.interStimulusDelayMs), () {
      if (!mounted) return;

      setState(() {
        _activeStimulus = config;
        _stimulusVisible = !config.isFalsePositiveCheck;
        _stimulusAppearedAt = DateTime.now();
        _respondedToCurrent = false;
      });

      _stimulusTimer?.cancel();
      _stimulusTimer = Timer(Duration(milliseconds: config.durationMs), () {
        if (!mounted) return;
        setState(() {
          _stimulusVisible = false;
        });

        // Si aucune réponse pendant l'apparition (stimulus manqué ou Faux Négatif)
        _postStimulusTimer?.cancel();
        _postStimulusTimer = Timer(Duration(milliseconds: _engine!.settings.postStimulusResponseWindowMs), () {
          if (!mounted) return;
          if (!_respondedToCurrent && _activeStimulus != null) {
            _recordResponse(wasSeen: false, reactionTimeMs: null);
          }
        });
      });
    });
  }

  void _onUserSawStimulus() {
    if (_phase != VisualFieldPhase.testing) return;

    if (_activeStimulus != null && !_respondedToCurrent) {
      final now = DateTime.now();
      final reactionTimeMs = _stimulusAppearedAt != null
          ? now.difference(_stimulusAppearedAt!).inMilliseconds.toDouble()
          : null;

      _recordResponse(wasSeen: true, reactionTimeMs: reactionTimeMs);
    }
  }


  void _recordResponse({required bool wasSeen, required double? reactionTimeMs}) {
    if (_activeStimulus == null || _respondedToCurrent) return;
    _respondedToCurrent = true;

    final config = _activeStimulus!;
    final point = VisualFieldGridPoint(
      id: config.id,
      x: config.x,
      y: config.y,
      quadrant: config.quadrant,
      fixationCorner: config.fixationCorner,
      intensity: config.intensity,
      size: config.sizePx,
      wasSeen: wasSeen,
      reactionTimeMs: reactionTimeMs,
      isFalsePositiveCheck: config.isFalsePositiveCheck,
      isFalseNegativeCheck: config.isFalseNegativeCheck,
      isRepeat: config.isRepeat,
      originalPointId: config.originalPointId,
      timestamp: DateTime.now(),
    );

    _recordedPoints.add(point);

    // Répétition contrôlée d'une zone douteuse (stimulus régulier manqué)
    if (!wasSeen &&
        !config.isFalsePositiveCheck &&
        !config.isFalseNegativeCheck &&
        !config.isRepeat &&
        _repeatCountThisCorner < maxRepeatsPerCorner) {
      _repeatCountThisCorner++;
      _currentSequence.add(StimulusConfig(
        id: '${config.id}_rep',
        x: config.x,
        y: config.y,
        quadrant: config.quadrant,
        fixationCorner: config.fixationCorner,
        intensity: config.intensity,
        sizePx: config.sizePx,
        durationMs: config.durationMs,
        interStimulusDelayMs: config.interStimulusDelayMs,
        isRepeat: true,
        originalPointId: config.id,
      ));
    }

    _stimulusIndex++;
    _activeStimulus = null;

    _scheduleNextStimulus();
  }

  void _onCornerCompleted() {
    _stimulusTimer?.cancel();
    _interStimulusTimer?.cancel();
    _fixationSubscription?.cancel(); // Arrêter l'écoute pour ce coin
    _eyeTracker.stopTracking();

    if (_cornerIndex < _corners.length - 1) {
      setState(() {
        _cornerIndex++;
        _phase = VisualFieldPhase.cornerInstruction;
      });
    } else {
      _processEyeResults();
    }
  }

  Future<void> _processEyeResults() async {
    _eyeTracker.stopTracking();
    _fixationSubscription?.cancel();
    
    setState(() {
      _phase = VisualFieldPhase.calculating;
    });

    await Future.delayed(const Duration(milliseconds: 1200)); // "Le test est en cours..." UX

    final result = _engine!.compileResult(
      eye: _currentEye,
      recordedPoints: List.from(_recordedPoints),
      fixationLosses: _fixationLosses, // Maintenant utilise le vrai compteur
    );

    // Enregistrement dans le TestSessionNotifier
    ref.read(testSessionProvider.notifier).recordVisualField(result);

    if (_currentEye == EyeSide.od) {
      // Pass à l'œil gauche
      setState(() {
        _currentEye = EyeSide.og;
        _cornerIndex = 0;
        _recordedPoints.clear();
        _phase = VisualFieldPhase.eyeSelection;
      });
    } else {
      // Les deux yeux sont terminés -> Navigation
      setState(() {
        _phase = VisualFieldPhase.finished;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        final session = ref.read(testSessionProvider);
        if (session.currentTest == TestType.colorVision) {
          context.go('/test-couleurs');
        } else {
          context.go('/resultats');
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(testSessionProvider);
    final screeningContext = ref.watch(screeningContextProvider);
    
    // Initialiser le moteur avec le profil rapide et l'étalonnage écran si disponible
    _engine ??= VisualFieldEngine(
      settings: VisualFieldStimulusSettings.fastScreening,
      screenCalibration: (screeningContext.hasPpi && screeningContext.hasDistanceEstimate)
          ? ScreenCalibrationData(
              ppi: screeningContext.ppi,
              viewingDistanceCm: screeningContext.compensatedDistanceCm,
              screenSizePx: Size(MediaQuery.of(context).size.width, MediaQuery.of(context).size.height),
            )
          : null,
    );

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        if (_phase == VisualFieldPhase.testing &&
            (event.logicalKey == LogicalKeyboardKey.space ||
                event.logicalKey == LogicalKeyboardKey.enter)) {
          _onUserSawStimulus();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960, maxHeight: 760),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final stageSize = Size(
                  constraints.maxWidth,
                  constraints.maxHeight,
                );
                return Stack(
                  children: [
                    // 1. Zone d'épreuve active (fixation + stimuli + bouton JE VOIS)
                    if (_phase == VisualFieldPhase.testing)
                      _buildTestingArea(stageSize),

                    // 2. Écran de transition ou sélection de l'œil
                    if (_phase == VisualFieldPhase.eyeSelection)
                      _buildEyeSelectionScreen(),

                    // 3. Instruction du coin de fixation
                    if (_phase == VisualFieldPhase.cornerInstruction)
                      _buildCornerInstructionScreen(),

                    // 4. Calculs en cours ("Le test est en cours...")
                    if (_phase == VisualFieldPhase.calculating)
                      _buildCalculatingScreen(),

                    // 5. Barre d'en-tête et progression
                    if (_phase == VisualFieldPhase.testing)
                      _buildTopHeader(session),
                  ],
                );
              },
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildTestingArea(Size stageSize) {
    final corner = _corners[_cornerIndex];

    return Container(
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.12),
          width: 1,
        ),
      ),
      child: Stack(
        children: [
          // Croix de fixation rouge fixée dans le coin
          Positioned(
            left: _cornerLeft(corner, stageSize),
            top: _cornerTop(corner, stageSize),
            child: Container(
              padding: const EdgeInsets.all(8),
              child: const Icon(
                Icons.add,
                color: Colors.red,
                size: 32,
              ),
            ),
          ),

          // Stimulus blanc bref apparaissant sur la grille
          if (_stimulusVisible && _activeStimulus != null)
            Positioned(
              left: _mapXToPx(_activeStimulus!.x, stageSize),
              top: _mapYToPx(_activeStimulus!.y, stageSize),
              child: Container(
                width: _activeStimulus!.sizePx,
                height: _activeStimulus!.sizePx,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: _activeStimulus!.intensity),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.8),
                      blurRadius: 10,
                    ),
                  ],
                ),
              ),
            ),

          // Bouton fixe "JE VOIS"
          Positioned(
            left: 24,
            right: 24,
            bottom: 24,
            child: Center(
              child: SizedBox(
                width: math.min(stageSize.width - 48, 280),
                height: 64,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: Colors.black,
                    elevation: 8,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(32),
                    ),
                  ),
                  onPressed: _onUserSawStimulus,
                  icon: const Icon(Icons.visibility_rounded, size: 28),
                  label: Text(
                    AppLocalizations.of(context)!.jeVois,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopHeader(TestSession session) {
    final l10n = AppLocalizations.of(context)!;
    final totalStimuli = _currentSequence.length;
    final progress = totalStimuli > 0 ? (_stimulusIndex / totalStimuli) : 0.0;
    final eyeName = _currentEye == EyeSide.od ? l10n.oeilDroitLabel : l10n.oeilGaucheLabel;

    return Positioned(
      top: 12,
      left: 16,
      right: 16,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(9999),
          border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '$eyeName · ${l10n.tourIndex(_cornerIndex + 1, _corners.length)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 80,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: AppColors.outlineVariant.withValues(alpha: 0.3),
                  valueColor: const AlwaysStoppedAnimation(AppColors.secondary),
                  minHeight: 6,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEyeSelectionScreen() {
    final l10n = AppLocalizations.of(context)!;
    final eyeLabel = _currentEye == EyeSide.od ? '${l10n.oeilDroitLabel} (OD)' : '${l10n.oeilGaucheLabel} (OG)';
    final coverEye = _currentEye == EyeSide.od ? l10n.oeilGaucheLabel.toLowerCase() : l10n.oeilDroitLabel.toLowerCase();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _currentEye == EyeSide.od ? Icons.visibility : Icons.visibility_outlined,
                size: 64,
                color: AppColors.secondary,
              ),
              const SizedBox(height: 20),
              Text(
                '${l10n.preparationLabel} : $eyeLabel',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.cachezOeil(coverEye),
                style: const TextStyle(
                  color: AppColors.outlineVariant,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  _startCornerTest(_corners[_cornerIndex]);
                },
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(AppLocalizations.of(context)!.pretDemarrerLaSequence,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCornerInstructionScreen() {
    final corner = _corners[_cornerIndex];

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.center_focus_strong_rounded, size: 56, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                '${AppLocalizations.of(context)!.positionDeFixation} : ${_cornerLabel(corner, AppLocalizations.of(context)!)}',
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                AppLocalizations.of(context)!.fixezLaCroixRougeCoinEcran,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.outlineVariant, fontSize: 14),
              ),
              const SizedBox(height: 28),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => _startCornerTest(corner),
                child: Text(AppLocalizations.of(context)!.continuer, style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCalculatingScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppColors.secondary),
          const SizedBox(height: 24),
          Text(AppLocalizations.of(context)!.leTestEstEnCours,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(AppLocalizations.of(context)!.generationDeLaCarteDeSensibiliteEtAnalyse,
            style: const TextStyle(color: AppColors.outlineVariant, fontSize: 13),
          ),
        ],
      ),
    );
  }

  double _cornerLeft(String corner, Size stageSize) {
    final width = stageSize.width;
    switch (corner) {
      case 'bas_gauche':
      case 'haut_gauche':
        return 24;
      case 'bas_droite':
      case 'haut_droite':
      default:
        return math.max(24, width - 64);
    }
  }

  static const double _topAreaHeight = 64.0;
  static const double _bottomAreaHeight = 110.0;

  double _cornerTop(String corner, Size stageSize) {
    final height = stageSize.height;
    switch (corner) {
      case 'haut_gauche':
      case 'haut_droite':
        return _topAreaHeight + 10;
      case 'bas_gauche':
      case 'bas_droite':
      default:
        return math.max(_topAreaHeight + 20, height - _bottomAreaHeight - 40);
    }
  }

  double _mapXToPx(double x, Size stageSize) {
    final width = stageSize.width;
    return (width / 2) + (x * (width / 2) * 0.85);
  }

  double _mapYToPx(double y, Size stageSize) {
    final height = stageSize.height;
    final usableHeight = math.max(100.0, height - _topAreaHeight - _bottomAreaHeight);
    final centerY = _topAreaHeight + (usableHeight / 2);
    return centerY + (y * (usableHeight / 2) * 0.85);
  }

  String _cornerLabel(String corner, AppLocalizations l10n) {
    switch (corner) {
      case 'bas_gauche':
        return l10n.angleBasGauche;
      case 'bas_droite':
        return l10n.angleBasDroit;
      case 'haut_droite':
        return l10n.angleHautDroit;
      case 'haut_gauche':
        return l10n.angleHautGauche;
      default:
        return corner;
    }
  }

  /// Retourne la position de la cible de fixation en coordonnées normalisées [-1, 1] x [-1, 1]
  /// pour le coin donné. Utilisé par RealEyeTrackingService pour vérifier la fixation.
  Offset _getFixationTargetPosition(String corner) {
    switch (corner) {
      case 'haut_gauche':
        return const Offset(-0.85, -0.85);
      case 'haut_droite':
        return const Offset(0.85, -0.85);
      case 'bas_gauche':
        return const Offset(-0.85, 0.85);
      case 'bas_droite':
        return const Offset(0.85, 0.85);
      default:
        return const Offset(0, 0);
    }
  }
}
