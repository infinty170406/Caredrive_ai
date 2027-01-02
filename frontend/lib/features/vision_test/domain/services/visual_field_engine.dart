import 'dart:math' as math;
import 'dart:ui' show Size;
import '../entities/clinical_test_models.dart';
import '../entities/test_entities.dart';
import 'reaction_time_analyzer.dart';
import 'reliability_calculator.dart';
import 'stimulus_generator.dart';

/// Statut de progression de l'épreuve du champ visuel.
enum VisualFieldPhase {
  calibration,
  eyeSelection,
  cornerInstruction,
  testing,
  calculating,
  finished,
}

/// Configuration d'étalonnage écran pour le calcul des angles visuels réels.
class ScreenCalibrationData {
  final double ppi; // Pixels par pouce de l'écran
  final double viewingDistanceCm; // Distance de vue en cm
  final Size screenSizePx; // Taille de l'écran en pixels

  const ScreenCalibrationData({
    required this.ppi,
    required this.viewingDistanceCm,
    required this.screenSizePx,
  });

  /// Calcule l'angle visuel en degrés pour une taille en pixels à la distance donnée
  double pixelsToVisualDegrees(double pixels) {
    if (ppi <= 0 || viewingDistanceCm <= 0) return 0.0;
    final mmPerPixel = 25.4 / ppi;
    final sizeMm = pixels * mmPerPixel;
    final distanceMm = viewingDistanceCm * 10;
    // Angle = 2 * arctan(taille / (2 * distance))
    return 2 * math.atan(sizeMm / (2 * distanceMm)) * (180 / math.pi);
  }

  /// Calcule l'angle visuel pour une position normalisée [-1, 1] 
  double normalizedToVisualDegrees(double normalizedCoord, bool isHorizontal) {
    final screenDimPx = isHorizontal ? screenSizePx.width : screenSizePx.height;
    final pixels = (normalizedCoord + 1) / 2 * screenDimPx;
    return pixelsToVisualDegrees(pixels);
  }

  factory ScreenCalibrationData.defaultValues() {
    return const ScreenCalibrationData(
      ppi: 300.0,
      viewingDistanceCm: 40.0,
      screenSizePx: Size(393, 852),
    );
  }
}

/// Moteur principal du protocole du champ visuel (inspiré de Melbourne Rapid Fields).
class VisualFieldEngine {
  final StimulusGenerator _stimulusGenerator;
  final ReactionTimeAnalyzer _reactionTimeAnalyzer;
  final ReliabilityCalculator _reliabilityCalculator;
  final VisualFieldStimulusSettings settings;
  final ScreenCalibrationData? screenCalibration;

  /// Séquence des 4 coins de fixation selon le protocole Melbourne Rapid Fields.
  /// L'ordre est optimisé pour réduire la fatigue : coins opposés alternés.
  static const List<String> cornerSequence = [
    'haut_gauche',
    'bas_droite',
    'haut_droite',
    'bas_gauche',
  ];

  VisualFieldEngine({
    VisualFieldStimulusSettings? settings,
    StimulusGenerator? stimulusGenerator,
    ReactionTimeAnalyzer? reactionTimeAnalyzer,
    ReliabilityCalculator? reliabilityCalculator,
    this.screenCalibration,
  })  : settings = settings ??
            stimulusGenerator?.settings ??
            VisualFieldStimulusSettings.seniorAccessible,
        _stimulusGenerator = stimulusGenerator ??
            StimulusGenerator(
              settings: settings ??
                  VisualFieldStimulusSettings.seniorAccessible,
            ),
        _reactionTimeAnalyzer =
            reactionTimeAnalyzer ?? const ReactionTimeAnalyzer(),
        _reliabilityCalculator =
            reliabilityCalculator ?? const ReliabilityCalculator();

  /// Génère la séquence complète des stimuli pour un coin de fixation.
  List<StimulusConfig> prepareCornerSequence({
    required String corner,
    required List<VisualFieldGridPoint> existingPoints,
    int gridColumns = 4,
    int gridRows = 4,
  }) {
    return _stimulusGenerator.generateSequenceForCorner(
      fixationCorner: corner,
      previouslySeenPoints: existingPoints.where((p) => p.wasSeen).toList(),
      gridColumns: gridColumns,
      gridRows: gridRows,
    );
  }

  /// Traite l'ensemble des réponses d'un œil et génère la structure [VisualFieldResult].
  VisualFieldResult compileResult({
    required EyeSide eye,
    required List<VisualFieldGridPoint> recordedPoints,
    required int fixationLosses,
  }) {
    final regularPoints = recordedPoints.where((p) => !p.isFalsePositiveCheck && !p.isFalseNegativeCheck).toList();
    final fpPoints = recordedPoints.where((p) => p.isFalsePositiveCheck).toList();
    final fnPoints = recordedPoints.where((p) => p.isFalseNegativeCheck).toList();

    // Consolidation déterministe des zones répétées :
    // Chaque zone de base est résolue selon l'essai de confirmation
    final consolidatedMap = <String, VisualFieldGridPoint>{};
    for (final pt in regularPoints) {
      final baseId = pt.originalPointId ?? pt.id;
      if (!consolidatedMap.containsKey(baseId)) {
        consolidatedMap[baseId] = pt;
      } else {
        // En cas de répétition : si le point a été vu lors du re-test, il est confirmé vu
        if (pt.wasSeen) {
          consolidatedMap[baseId] = pt;
        } else {
          // Si non vu lors du re-test, la non-détection est confirmée
          consolidatedMap[baseId] = pt;
        }
      }
    }
    final consolidatedRegularPoints = consolidatedMap.values.toList();

    final stimuliPresented = consolidatedRegularPoints.length;
    final stimuliSeen = consolidatedRegularPoints.where((p) => p.wasSeen).length;
    final stimuliMissed = stimuliPresented - stimuliSeen;

    final falsePositives = fpPoints.where((p) => p.wasSeen).length; // Appui quand pas de stimulus
    final falseNegatives = fnPoints.where((p) => !p.wasSeen).length; // Pas d'appui sur stimulus très lumineux

    // Extraction des temps de réaction des points effectivement perçus
    final reactionTimesMs = consolidatedRegularPoints
        .where((p) => p.wasSeen && p.reactionTimeMs != null)
        .map((p) => p.reactionTimeMs!)
        .toList();

    final rtMetrics = _reactionTimeAnalyzer.analyze(reactionTimesMs);

    // Calcul de la fiabilité
    final reliability = _reliabilityCalculator.calculate(
      falsePositivesCount: falsePositives,
      falsePositivesTrials: fpPoints.length,
      falseNegativesCount: falseNegatives,
      falseNegativesTrials: fnPoints.length,
      fixationLossesCount: fixationLosses,
      totalStimuliPresented: consolidatedRegularPoints.length,
      reactionTimesMs: reactionTimesMs,
    );

    // Sensibilité par quadrant (pourcentage de détection 0.0 à 100.0)
    final quadrantSensitivities = <String, double>{};
    for (final quad in ['haut_gauche', 'haut_droite', 'bas_gauche', 'bas_droite']) {
      final quadPoints = consolidatedRegularPoints.where((p) => p.quadrant == quad).toList();
      if (quadPoints.isNotEmpty) {
        final quadSeen = quadPoints.where((p) => p.wasSeen).length;
        quadrantSensitivities[quad] = (quadSeen / quadPoints.length) * 100.0;
      } else {
        quadrantSensitivities[quad] = 100.0;
      }
    }

    // Calcul de l'étendue périmétrique (protocole MRF 4 coins : la grille normalisée
    // [-0.8, +0.8] couvre jusqu'à 165° horizontal et ±40° vertical grâce au déplacement
    // de la croix de fixation dans les 4 angles).
    int horizontalExtentDeg;
    int verticalUpDeg;
    int verticalDownDeg;

    final seenPoints = consolidatedRegularPoints.where((p) => p.wasSeen).toList();
    final overallRatio =
        stimuliPresented > 0 ? (stimuliSeen / stimuliPresented) : 1.0;

    if (seenPoints.isNotEmpty) {
      final maxX = seenPoints.map((p) => p.x).reduce(math.max);
      final minX = seenPoints.map((p) => p.x).reduce(math.min);
      final horizontalSpanCoverage = ((maxX - minX) / 1.4).clamp(0.0, 1.0);
      horizontalExtentDeg =
          (60 + horizontalSpanCoverage * overallRatio * 105).round().clamp(60, 170);

      final upperPoints = seenPoints.where((p) => p.y < 0).toList();
      if (upperPoints.isNotEmpty) {
        final maxUpReach =
            (upperPoints.map((p) => p.y.abs()).reduce(math.max) / 0.7)
                .clamp(0.0, 1.0);
        verticalUpDeg =
            (10 + maxUpReach * overallRatio * 30).round().clamp(10, 45);
      } else {
        verticalUpDeg = 12;
      }

      final lowerPoints = seenPoints.where((p) => p.y > 0).toList();
      if (lowerPoints.isNotEmpty) {
        final maxDownReach =
            (lowerPoints.map((p) => p.y.abs()).reduce(math.max) / 0.7)
                .clamp(0.0, 1.0);
        verticalDownDeg =
            (10 + maxDownReach * overallRatio * 30).round().clamp(10, 45);
      } else {
        verticalDownDeg = 12;
      }
    } else {
      horizontalExtentDeg = 60;
      verticalUpDeg = 10;
      verticalDownDeg = 10;
    }

    return VisualFieldResult(
      horizontalExtentDeg: horizontalExtentDeg,
      verticalUpDeg: verticalUpDeg,
      verticalDownDeg: verticalDownDeg,
      eye: eye,
      stimuliPresented: stimuliPresented,
      stimuliSeen: stimuliSeen,
      stimuliMissed: stimuliMissed,
      falsePositives: falsePositives,
      falseNegatives: falseNegatives,
      fixationLosses: fixationLosses,
      meanReactionTimeMs: rtMetrics.meanMs,
      minReactionTimeMs: rtMetrics.minMs,
      maxReactionTimeMs: rtMetrics.maxMs,
      quadrantSensitivities: quadrantSensitivities,
      gridPoints: consolidatedRegularPoints,
      reliabilityLevel: reliability,
    );
  }
}
