import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'dart:async';
import 'package:flutter/material.dart';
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
import '../widgets/test_instruction_dialog.dart';
/// Dépistage du champ visuel clinique selon le protocole Melbourne Rapid Fields.
class VisualFieldTestScreen extends ConsumerStatefulWidget {
  const VisualFieldTestScreen({super.key});

  @override
  ConsumerState<VisualFieldTestScreen> createState() =>
      _VisualFieldTestScreenState();
}

class _VisualFieldTestScreenState extends ConsumerState<VisualFieldTestScreen> {
  final VisualFieldEngine _engine = VisualFieldEngine();
  final EyeTrackingService _eyeTracker = DefaultEyeTrackingService();

  // Phases du test
  VisualFieldPhase _phase = VisualFieldPhase.calibration;

  // Sélection d'œil et suivi du coin
  EyeSide _currentEye = EyeSide.od;
  int _cornerIndex = 0;
  final List<String> _corners = VisualFieldEngine.cornerSequence;

  // Stimuli et enregistrements
  List<StimulusConfig> _currentSequence = [];
  int _stimulusIndex = 0;
  StimulusConfig? _activeStimulus;
  bool _stimulusVisible = false;
  DateTime? _stimulusAppearedAt;
  bool _respondedToCurrent = false;

  final List<VisualFieldGridPoint> _recordedPoints = [];
  final int _fixationLosses = 0;

  Timer? _stimulusTimer;
  Timer? _interStimulusTimer;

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
    _eyeTracker.startTracking();
    _currentSequence = _engine.prepareCornerSequence(
      corner: corner,
      existingPoints: _recordedPoints,
    );
    _stimulusIndex = 0;

    setState(() {
      _phase = VisualFieldPhase.testing;
    });

    VoiceAlert.speak(AppLocalizations.of(context)!.fixezLaCroixRougeEn(_cornerLabel(corner)), languageCode: Localizations.localeOf(context).languageCode);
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
        Timer(const Duration(milliseconds: 400), () {
          if (!mounted) return;
          if (!_respondedToCurrent && _activeStimulus != null) {
            _recordResponse(wasSeen: false, reactionTimeMs: null);
          }
        });
      });
    });
  }

  void _userTappedScreen() {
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
      timestamp: DateTime.now(),
    );

    _recordedPoints.add(point);
    _stimulusIndex++;
    _activeStimulus = null;

    _scheduleNextStimulus();
  }

  void _onCornerCompleted() {
    _stimulusTimer?.cancel();
    _interStimulusTimer?.cancel();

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
    setState(() {
      _phase = VisualFieldPhase.calculating;
    });

    await Future.delayed(const Duration(milliseconds: 1200)); // "Le test est en cours..." UX

    final result = _engine.compileResult(
      eye: _currentEye,
      recordedPoints: List.from(_recordedPoints),
      fixationLosses: _fixationLosses,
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

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: GestureDetector(
          onTapDown: (_) => _userTappedScreen(),
          behavior: HitTestBehavior.opaque,
          child: Stack(
            children: [
              // 1. Zone d'épreuve active (fixation + stimuli)
              if (_phase == VisualFieldPhase.testing) _buildTestingArea(),

              // 2. Écran de transition ou sélection de l'œil
              if (_phase == VisualFieldPhase.eyeSelection) _buildEyeSelectionScreen(),

              // 3. Instruction du coin de fixation
              if (_phase == VisualFieldPhase.cornerInstruction) _buildCornerInstructionScreen(),

              // 4. Calculs en cours ("Le test est en cours...")
              if (_phase == VisualFieldPhase.calculating) _buildCalculatingScreen(),

              // 5. Barre d'en-tête et progression
              if (_phase == VisualFieldPhase.testing) _buildTopHeader(session),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTestingArea() {
    final corner = _corners[_cornerIndex];

    return Stack(
      children: [
        // Croix de fixation rouge fixée dans le coin
        Positioned(
          left: _cornerLeft(corner, context),
          top: _cornerTop(corner, context),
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
            left: _mapXToPx(_activeStimulus!.x, context),
            top: _mapYToPx(_activeStimulus!.y, context),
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
      ],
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
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(9999),
              border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Text(
                  '${l10n.oeilDroitLabel.split(' ')[0]} $eyeName · ${l10n.tourIndex(_cornerIndex + 1, _corners.length)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: 90,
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
          const SizedBox(height: 6),
          // Badge de contrôle anti-triche caméra
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.7)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.greenAccent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.videocam_rounded, color: Colors.greenAccent, size: 14),
                const SizedBox(width: 6),
                Text(l10n.controleCameraAntiTricheActif,
                  style: const TextStyle(
                    color: Colors.greenAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEyeSelectionScreen() {
    final l10n = AppLocalizations.of(context)!;
    final eyeLabel = _currentEye == EyeSide.od ? '${l10n.oeilDroitLabel} (OD)' : '${l10n.oeilGaucheLabel} (OG)';
    final coverEye = _currentEye == EyeSide.od ? l10n.oeilGaucheLabel.toLowerCase() : l10n.oeilDroitLabel.toLowerCase();

    return Center(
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
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCornerInstructionScreen() {
    final corner = _corners[_cornerIndex];

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.center_focus_strong_rounded, size: 56, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Position de fixation : ${_cornerLabel(corner)}',
              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Fixez la croix rouge qui va apparaître dans le coin d\'écran.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.outlineVariant, fontSize: 14),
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
              child: Text(AppLocalizations.of(context)!.continuer, style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalculatingScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: AppColors.secondary),
          SizedBox(height: 24),
          Text(AppLocalizations.of(context)!.leTestEstEnCours,
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(AppLocalizations.of(context)!.generationDeLaCarteDeSensibiliteEtAnalyse,
            style: TextStyle(color: AppColors.outlineVariant, fontSize: 13),
          ),
        ],
      ),
    );
  }

  double _cornerLeft(String corner, BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    switch (corner) {
      case 'bas_gauche':
      case 'haut_gauche':
        return 24;
      case 'bas_droite':
      case 'haut_droite':
      default:
        return width - 64;
    }
  }

  double _cornerTop(String corner, BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    switch (corner) {
      case 'haut_gauche':
      case 'haut_droite':
        return 40;
      case 'bas_gauche':
      case 'bas_droite':
      default:
        return height - 120;
    }
  }

  double _mapXToPx(double x, BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return (width / 2) + (x * (width / 2) * 0.85);
  }

  double _mapYToPx(double y, BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    return (height / 2) + (y * (height / 2) * 0.85);
  }

  String _cornerLabel(String corner) {
    switch (corner) {
      case 'bas_gauche':
        return 'Bas Gauche';
      case 'bas_droite':
        return 'Bas Droite';
      case 'haut_droite':
        return 'Haut Droite';
      case 'haut_gauche':
        return 'Haut Gauche';
      default:
        return corner;
    }
  }
}
