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

/// Moteur principal du protocole du champ visuel (inspiré de Melbourne Rapid Fields).
class VisualFieldEngine {
  final StimulusGenerator _stimulusGenerator;
  final ReactionTimeAnalyzer _reactionTimeAnalyzer;
  final ReliabilityCalculator _reliabilityCalculator;

  static const List<String> cornerSequence = [
    'haut_gauche',
    'bas_droite',
  ];

  VisualFieldEngine({
    StimulusGenerator? stimulusGenerator,
    ReactionTimeAnalyzer? reactionTimeAnalyzer,
    ReliabilityCalculator? reliabilityCalculator,
  })  : _stimulusGenerator = stimulusGenerator ?? StimulusGenerator(),
        _reactionTimeAnalyzer = reactionTimeAnalyzer ?? const ReactionTimeAnalyzer(),
        _reliabilityCalculator = reliabilityCalculator ?? const ReliabilityCalculator();

  /// Génère la séquence complète des stimuli pour un coin de fixation.
  List<StimulusConfig> prepareCornerSequence({
    required String corner,
    required List<VisualFieldGridPoint> existingPoints,
  }) {
    return _stimulusGenerator.generateSequenceForCorner(
      fixationCorner: corner,
      previouslySeenPoints: existingPoints.where((p) => p.wasSeen).toList(),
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

    final stimuliPresented = regularPoints.length;
    final stimuliSeen = regularPoints.where((p) => p.wasSeen).length;
    final stimuliMissed = stimuliPresented - stimuliSeen;

    final falsePositives = fpPoints.where((p) => p.wasSeen).length; // Appui quand pas de stimulus
    final falseNegatives = fnPoints.where((p) => !p.wasSeen).length; // Pas d'appui sur stimulus très lumineux

    // Extraction des temps de réaction
    final reactionTimesMs = recordedPoints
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
      totalStimuliPresented: recordedPoints.length,
      reactionTimesMs: reactionTimesMs,
    );

    // Sensibilité par quadrant (pourcentage de détection 0.0 à 100.0)
    final quadrantSensitivities = <String, double>{};
    for (final quad in ['haut_gauche', 'haut_droite', 'bas_gauche', 'bas_droite']) {
      final quadPoints = regularPoints.where((p) => p.quadrant == quad).toList();
      if (quadPoints.isNotEmpty) {
        final quadSeen = quadPoints.where((p) => p.wasSeen).length;
        quadrantSensitivities[quad] = (quadSeen / quadPoints.length) * 100.0;
      } else {
        quadrantSensitivities[quad] = 100.0;
      }
    }

    // Calcul de l'étendue en degrés pour rétro-compatibilité
    final overallRatio = stimuliPresented > 0 ? (stimuliSeen / stimuliPresented) : 1.0;
    final horizontalExtentDeg = (90 + overallRatio * 80).round().clamp(60, 170);
    final verticalUpDeg = (15 + overallRatio * 25).round().clamp(10, 45);
    final verticalDownDeg = (15 + overallRatio * 25).round().clamp(10, 45);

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
      gridPoints: recordedPoints,
      reliabilityLevel: reliability,
    );
  }
}
