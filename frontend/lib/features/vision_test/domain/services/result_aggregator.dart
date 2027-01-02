import '../entities/clinical_test_models.dart';
import '../entities/driver_candidate.dart';
import '../entities/test_entities.dart';

/// Service d'agrégation clinique pour structurer l'ensemble des mesures
/// destinées à l'évaluation IA et à la synchronisation backend.
class ResultAggregator {
  const ResultAggregator();

  /// Génère l'objet complet [AiVisionAssessmentPayload] contenant l'intégralité des mesures.
  AiVisionAssessmentPayload buildAiPayload({
    required TestSession session,
    required DriverCandidate? candidate,
    required double workingDistanceCm,
  }) {
    final vfOD = session.visualFieldOD;
    final vfOG = session.visualFieldOG;
    final glareRecoveryList = session.glareRecoveryResults;

    final vfODMap = vfOD != null
        ? {
            'horizontal_extent_deg': vfOD.horizontalExtentDeg,
            'vertical_up_deg': vfOD.verticalUpDeg,
            'vertical_down_deg': vfOD.verticalDownDeg,
            'stimuli_presented': vfOD.stimuliPresented,
            'stimuli_seen': vfOD.stimuliSeen,
            'stimuli_missed': vfOD.stimuliMissed,
            'false_positives': vfOD.falsePositives,
            'false_negatives': vfOD.falseNegatives,
            'fixation_losses': vfOD.fixationLosses,
            'mean_reaction_time_ms': vfOD.meanReactionTimeMs,
            'min_reaction_time_ms': vfOD.minReactionTimeMs,
            'max_reaction_time_ms': vfOD.maxReactionTimeMs,
            'reliability_level': vfOD.reliabilityLevel.label,
            'quadrant_sensitivities': vfOD.quadrantSensitivities,
          }
        : <String, dynamic>{};

    final vfOGMap = vfOG != null
        ? {
            'horizontal_extent_deg': vfOG.horizontalExtentDeg,
            'vertical_up_deg': vfOG.verticalUpDeg,
            'vertical_down_deg': vfOG.verticalDownDeg,
            'stimuli_presented': vfOG.stimuliPresented,
            'stimuli_seen': vfOG.stimuliSeen,
            'stimuli_missed': vfOG.stimuliMissed,
            'false_positives': vfOG.falsePositives,
            'false_negatives': vfOG.falseNegatives,
            'fixation_losses': vfOG.fixationLosses,
            'mean_reaction_time_ms': vfOG.meanReactionTimeMs,
            'min_reaction_time_ms': vfOG.minReactionTimeMs,
            'max_reaction_time_ms': vfOG.maxReactionTimeMs,
            'reliability_level': vfOG.reliabilityLevel.label,
            'quadrant_sensitivities': vfOG.quadrantSensitivities,
          }
        : <String, dynamic>{};

    final glareMap = {
      'trial_count': glareRecoveryList.length,
      'mean_recovery_time_seconds': session.meanRecoveryTimeSeconds ?? 0.0,
      'trials': glareRecoveryList
          .map((r) => {
                'recovery_time_seconds': r.recoveryTimeSeconds,
                'target_read_correct': r.targetReadCorrect,
                'direction': r.direction,
              })
          .toList(),
    };

    final snellenMap = {
      'measured_acuity_od': session.measuredAcuityOD,
      'measured_acuity_og': session.measuredAcuityOG,
      'score_od': session.scoreOD,
      'score_og': session.scoreOG,
      'letters_od_count': session.letterTestsOD.length,
      'letters_og_count': session.letterTestsOG.length,
    };

    final reliabilityMap = {
      'cheat_warnings_triggered': session.cheatWarningsTriggered,
      'overall_score': session.overallScore,
      'aptitude_verdict': session.aptitude.name,
    };

    return AiVisionAssessmentPayload(
      candidateId: candidate?.nationalId ?? 'ANONYMOUS',
      licenseClass: session.licenseClass,
      assessedAt: DateTime.now(),
      workingDistanceCm: workingDistanceCm,
      visualFieldODData: vfODMap,
      visualFieldOGData: vfOGMap,
      glareAssessmentData: glareMap,
      snellenAssessmentData: snellenMap,
      globalReliabilityMetrics: reliabilityMap,
      cheatWarningsTriggered: session.cheatWarningsTriggered,
    );
  }
}
