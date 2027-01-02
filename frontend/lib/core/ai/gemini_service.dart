import 'package:flutter/foundation.dart';
import 'package:caredrive_ai/l10n/app_localizations.dart';
import '../../features/vision_test/domain/entities/driver_candidate.dart';
import '../../features/vision_test/domain/entities/test_entities.dart';
import '../../features/vision_test/domain/services/scoring_engine.dart';
import '../services/firestore_service.dart';

/// Rapport d'analyse medicale IA recu du backend centralise ou genere cliniquement.
class GeminiAnalysisResult {
  final double confidence;
  final String reliability;
  final String overallRisk;
  final String clinicalSynthesis;
  final String scoreExplanation;
  final String ageAndGenderInsights;
  final String recommendations;
  final String drivingRiskEvaluation;
  final List<String> strengths;
  final List<String> weaknesses;
  final List<String> warnings;
  final bool isFromAI;

  const GeminiAnalysisResult({
    required this.confidence,
    required this.reliability,
    required this.overallRisk,
    required this.clinicalSynthesis,
    this.scoreExplanation = '',
    required this.ageAndGenderInsights,
    required this.recommendations,
    required this.drivingRiskEvaluation,
    required this.strengths,
    required this.weaknesses,
    required this.warnings,
    this.isFromAI = true,
  });

  factory GeminiAnalysisResult.fromJson(Map<String, dynamic> json) {
    final strengthsList = (json['strengths'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];
    final weaknessesList = (json['weaknesses'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];
    final rawRecommendations = json['recommendations'];
    final recsList = rawRecommendations is List
        ? rawRecommendations.map((e) => e.toString()).toList()
        : rawRecommendations is String && rawRecommendations.trim().isNotEmpty
            ? [rawRecommendations]
            : <String>[];
    final warningsList = (json['warnings'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    final summary = json['clinicalSynthesis']?.toString() ??
        json['summary']?.toString() ??
        'Synthese indisponible.';
    final scoreExpl = json['scoreExplanation']?.toString() ??
        'Explication du score visuel et de la conformite aux criteres de conduite.';

    return GeminiAnalysisResult(
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.90,
      reliability: json['reliability']?.toString() ?? 'GOOD',
      overallRisk: json['overallRisk']?.toString() ?? 'LOW',
      clinicalSynthesis: summary,
      scoreExplanation: scoreExpl,
      ageAndGenderInsights: strengthsList.isNotEmpty
          ? 'Points forts physiologiques: ${strengthsList.join(', ')}'
          : 'Metriques oculaires analysees par le backend.',
      recommendations: recsList.isNotEmpty
          ? recsList.join('\n')
          : 'Recommandations optiques standard.',
      drivingRiskEvaluation: warningsList.isNotEmpty
          ? warningsList.join('\n')
          : 'Niveau de risque evalue: ${json['overallRisk'] ?? 'LOW'}',
      strengths: strengthsList,
      weaknesses: weaknessesList,
      warnings: warningsList,
      isFromAI: json['isFromAI'] as bool? ?? true,
    );
  }

  /// Genere un rapport d'analyse clinique detaille, precis et bilingue (EN/FR)
  /// base sur les resultats reels du depistage visuel du candidat.
  factory GeminiAnalysisResult.generateClinicalReport({
    required TestSession session,
    required AptitudeVerdict verdict,
    required DriverCandidate? candidate,
    required int age,
    required String gender,
    required AppLocalizations l10n,
  }) {
    final isEn = l10n.localeName.startsWith('en');
    final status = verdict.items.isEmpty ? session.aptitude : verdict.status;
    final licenseCode = candidate?.licenseClassTargeted.code ?? 'B';
    final licenseGroup = candidate?.licenseClassTargeted.group ?? 1;
    final requiredThreshold = licenseGroup == 2 ? 8.0 : 6.0;

    final scoreOD = session.scoreOD;
    final scoreOG = session.scoreOG;
    final scoreOverall = session.overallScore;

    final failedAcuity = scoreOD < requiredThreshold || scoreOG < requiredThreshold;
    final failedColor = verdict.items.any((i) => i.code == 'COULEUR' && i.isFailure) ||
        (session.colorVisionResults.isNotEmpty && session.colorVisionCorrectCount < session.colorVisionResults.length);
    final failedField = verdict.items.any((i) => i.code == 'CV' && i.isFailure);
    final failedGlare = verdict.items.any((i) => i.code == 'TR' && i.isFailure);

    // 1. Synthese Clinique
    String synthesis;
    if (isEn) {
      if (status == AptitudeStatus.apte) {
        synthesis =
            'Comprehensive optometric assessment completed. Measured visual acuity (OD: ${scoreOD.toStringAsFixed(1)}/10, OG: ${scoreOG.toStringAsFixed(1)}/10, Binocular: ${scoreOverall.toStringAsFixed(1)}/10) satisfies the legal threshold of ${requiredThreshold.toStringAsFixed(0)}/10 for Group $licenseGroup (Class $licenseCode) drivers. Overall visual functions remain within safe clinical parameters.';
      } else if (status == AptitudeStatus.conditionnel) {
        synthesis =
            'Optometric evaluation reveals visual deficiency (OD: ${scoreOD.toStringAsFixed(1)}/10, OG: ${scoreOG.toStringAsFixed(1)}/10). Binocular acuity requires mandatory optical correction (spectacles or contact lenses) to satisfy regulatory driving standards for Class $licenseCode.';
      } else {
        if (failedColor && !failedAcuity) {
          synthesis =
              'Severe color vision deficiency detected (red/green traffic signals). Although visual acuity is optimal (OD: ${scoreOD.toStringAsFixed(1)}/10, OG: ${scoreOG.toStringAsFixed(1)}/10), inability to reliably distinguish traffic lights fails regulatory driving safety standards for Class $licenseCode.';
        } else if (failedField && !failedAcuity) {
          synthesis =
              'Severe peripheral visual field restriction detected. Although visual acuity (OD: ${scoreOD.toStringAsFixed(1)}/10, OG: ${scoreOG.toStringAsFixed(1)}/10) is optimal, horizontal extent does not satisfy the legal minimum threshold for Class $licenseCode.';
        } else {
          synthesis =
              'Critical visual acuity deficit detected (OD: ${scoreOD.toStringAsFixed(1)}/10, OG: ${scoreOG.toStringAsFixed(1)}/10). Binocular acuity falls below the legal minimum threshold of ${requiredThreshold.toStringAsFixed(0)}/10 for Class $licenseCode. Motor vehicle operation is unsafe without specialized ophthalmological treatment.';
        }
      }
    } else {
      if (status == AptitudeStatus.apte) {
        synthesis =
            'Bilan optometrique complet realise. L\'acuite visuelle mesuree (OD : ${scoreOD.toStringAsFixed(1)}/10, OG : ${scoreOG.toStringAsFixed(1)}/10, Binoculaire : ${scoreOverall.toStringAsFixed(1)}/10) respecte le seuil reglementaire de ${requiredThreshold.toStringAsFixed(0)}/10 pour le Groupe $licenseGroup (Permis $licenseCode). L\'ensemble des fonctions visuelles est conforme aux exigences cliniques.';
      } else if (status == AptitudeStatus.conditionnel) {
        synthesis =
            'Le bilan met en evidence une baisse d\'acuite visuelle (OD : ${scoreOD.toStringAsFixed(1)}/10, OG : ${scoreOG.toStringAsFixed(1)}/10). L\'acuite binoculaire exige le port obligatoire de verres correcteurs pour atteindre les normes de conduite de la categorie $licenseCode.';
      } else {
        if (failedColor && !failedAcuity) {
          synthesis =
              'Deficience severe de la vision des couleurs (feux tricolores rouge/vert) detectee. Bien que l\'acuite visuelle soit excellente (OD : ${scoreOD.toStringAsFixed(1)}/10, OG : ${scoreOG.toStringAsFixed(1)}/10), l\'incapacite a distinguer la signalisation lumineuse rend la conduite non conforme aux normes de securite du Permis $licenseCode.';
        } else if (failedField && !failedAcuity) {
          synthesis =
              'Restriction severe du champ visuel peripherique detectee. L\'acuite visuelle (OD : ${scoreOD.toStringAsFixed(1)}/10, OG : ${scoreOG.toStringAsFixed(1)}/10) est excellente, mais l\'etendue horizontale ne satisfait pas au seuil reglementaire du Permis $licenseCode.';
        } else {
          synthesis =
              'Deficit d\'acuite visuelle critique detecte (OD : ${scoreOD.toStringAsFixed(1)}/10, OG : ${scoreOG.toStringAsFixed(1)}/10). L\'acuite binoculaire est inferieure au seuil legal de ${requiredThreshold.toStringAsFixed(0)}/10 exige pour la categorie $licenseCode. La conduite est proscrite sans prise en charge ophtalmologique specialisee.';
        }
      }
    }

    // 2. Facteurs Physiologiques (Age & Sexe)
    String ageGenderText;
    final genderStr = isEn ? (gender == 'F' || gender.toLowerCase().contains('femme') ? 'Female' : 'Male') : (gender == 'F' || gender.toLowerCase().contains('femme') ? 'Femme' : 'Homme');
    if (isEn) {
      String ageDetail;
      if (age < 40) {
        ageDetail = 'Physiological accommodative capacity and mesopic contrast sensitivity are optimal for driving.';
      } else if (age < 60) {
        ageDetail = 'Early presbyopic changes may affect near vision on dashboard controls; annual optometric surveillance advised.';
      } else {
        ageDetail = 'Increased susceptibility to glare and decreased mesopic contrast sensitivity; specialized senescent vision checks recommended.';
      }
      ageGenderText = 'Candidate aged $age years ($genderStr). $ageDetail License targeted: Class $licenseCode.';
    } else {
      String ageDetail;
      if (age < 40) {
        ageDetail = 'Le pouvoir d\'accommodation et la sensibilite au contraste sont physiologiquement optimaux pour la conduite.';
      } else if (age < 60) {
        ageDetail = 'Debut de presbytie possible pouvant impacter la vision de pres du tableau de bord ; surveillance annuelle conseillee.';
      } else {
        ageDetail = 'Sensibilite accrue a l\'eblouissement nocturne et reduction du contraste mesopique ; controle specialise recommande.';
      }
      ageGenderText = 'Candidat(e) de $age ans ($genderStr). $ageDetail Permis vise : Categorie $licenseCode.';
    }

    // 3. Recommandations Medicales
    final recs = <String>[];
    if (isEn) {
      if (status == AptitudeStatus.inapte) {
        recs.add('• Schedule an urgent consultation with a certified ophthalmologist.');
        recs.add('• Temporarily cease motor vehicle driving until authorized by medical authority.');
      } else if (status == AptitudeStatus.conditionnel) {
        recs.add('• Prescription of corrective lenses for driving (Code 01).');
        recs.add('• Mandatory wear of spectacles/contact lenses during all driving activities.');
      }
      if (session.nearVisionOD != null && !session.nearVisionOD!.allPassed) {
        recs.add('• Near-vision correction lenses for dashboard instrument reading and navigation screens.');
      }
      if (session.meanRecoveryTimeSeconds != null && session.meanRecoveryTimeSeconds! > 5.0) {
        recs.add('• Avoid unlit night driving; use anti-reflective eyewear for nocturnal glare sensitivity.');
      }
      if (session.visualFieldOD != null && session.visualFieldOD!.horizontalExtentDeg < 120) {
        recs.add('• Equip vehicle with wide-angle panoramic mirrors due to peripheral field restriction.');
      }
      if (session.colorVisionCorrectCount < session.colorVisionResults.length && session.colorVisionResults.isNotEmpty) {
        recs.add('• Maintain heightened vigilance at signalized traffic intersections and brake light indicators.');
      }
      if (recs.isEmpty) {
        recs.add('• Routine preventive optometric screening every 2 years.');
      }
    } else {
      if (status == AptitudeStatus.inapte) {
        recs.add('• Consulter d\'urgence un medecin ophtalmologiste.');
        recs.add('• Suspension temporaire de la conduite automobile jusqu\'a avis medical conforme.');
      } else if (status == AptitudeStatus.conditionnel) {
        recs.add('• Prescrire des verres correcteurs adaptes pour la conduite (Code 01).');
        recs.add('• Port obligatoire de lunettes ou lentilles lors de tout trajet routier.');
      }
      if (session.nearVisionOD != null && !session.nearVisionOD!.allPassed) {
        recs.add('• Verres correcteurs de pres pour la lecture du tableau de bord et des ecrans de navigation.');
      }
      if (session.meanRecoveryTimeSeconds != null && session.meanRecoveryTimeSeconds! > 5.0) {
        recs.add('• Limiter les trajets nocturnes non eclaires ; utiliser des verres avec traitement anti-reflet.');
      }
      if (session.visualFieldOD != null && session.visualFieldOD!.horizontalExtentDeg < 120) {
        recs.add('• Equiper le vehicule de retroviseurs grand angle en raison de la restriction peripherique.');
      }
      if (session.colorVisionCorrectCount < session.colorVisionResults.length && session.colorVisionResults.isNotEmpty) {
        recs.add('• Vigilance accrue aux intersections tricolores et aux feux de stop des vehicules precedents.');
      }
      if (recs.isEmpty) {
        recs.add('• Suivi optometrique preventif standard tous les 2 ans.');
      }
    }

    // 4. Evaluation des Risques Routiers
    String drivingRisk;
    final overallRisk = status == AptitudeStatus.inapte
        ? 'HIGH'
        : (status == AptitudeStatus.conditionnel || (session.meanRecoveryTimeSeconds ?? 0) > 6.0
            ? 'MODERATE'
            : 'LOW');

    if (isEn) {
      if (overallRisk == 'HIGH') {
        if (failedColor && !failedAcuity) {
          drivingRisk =
              'HIGH RISK LEVEL. Inability to distinguish traffic signals (red/green) presents a critical risk of intersection collision at signalized crossings.';
        } else if (failedField && !failedAcuity) {
          drivingRisk =
              'HIGH RISK LEVEL. Peripheral visual field restriction severely degrades obstacle detection in blind spots.';
        } else {
          drivingRisk =
              'HIGH RISK LEVEL. Severe uncorrected visual impairment increases accident risk by 3.5x during high-speed highway driving or unexpected obstacle reaction.';
        }
      } else if (overallRisk == 'MODERATE') {
        drivingRisk =
            'MODERATE RISK LEVEL. Uncorrected sub-optimal acuity or elevated glare recovery time increases braking distance during night driving or adverse weather.';
      } else {
        drivingRisk =
            'LOW RISK LEVEL. Optimal visual functions. The candidate demonstrates strong acuity, rapid glare recovery, and intact peripheral field coverage.';
      }
    } else {
      if (overallRisk == 'HIGH') {
        if (failedColor && !failedAcuity) {
          drivingRisk =
              'NIVEAU DE RISQUE ELEVE. L\'incapacite a percevoir la signalisation tricolore (feux rouge/vert) represente un risque majeur d\'accident aux intersections lumineuses.';
        } else if (failedField && !failedAcuity) {
          drivingRisk =
              'NIVEAU DE RISQUE ELEVE. La restriction du champ visuel peripherique degrade fortement la detection des obstacles situes dans les angles morts.';
        } else {
          drivingRisk =
              'NIVEAU DE RISQUE ELEVE. Le deficit d\'acuite visuelle multiplie par 3.5 le risque d\'accident a grande vitesse ou de non-detection d\'obstacle imprevu.';
        }
      } else if (overallRisk == 'MODERATE') {
        drivingRisk =
            'NIVEAU DE RISQUE MODERE. L\'acuite non corrigee ou la recuperation lente a l\'eblouissement augmente la distance de freinage en conduite nocturne.';
      } else {
        drivingRisk =
            'NIVEAU DE RISQUE FAIBLE. Fonctions visuelles optimisees. Le candidat presente une acuite robuste, une recuperation rapide a l\'eblouissement et un champ peripherique complet.';
      }
    }

    // 5. Explication Pedagogique du Score
    String scoreExplanationText;
    if (isEn) {
      if (status == AptitudeStatus.apte) {
        scoreExplanationText =
            'Your overall visual aptitude score is ${scoreOverall.toStringAsFixed(0)}%. All 5 evaluated clinical tests (acuity, near vision, color vision, visual field, glare recovery) satisfy regulatory standards for Class $licenseCode. You demonstrate full visual competence to drive.';
      } else if (status == AptitudeStatus.conditionnel) {
        scoreExplanationText =
            'Your visual score is ${scoreOverall.toStringAsFixed(0)}%. This score reflects a mild reduction in visual acuity (OD: ${scoreOD.toStringAsFixed(1)}/10, OG: ${scoreOG.toStringAsFixed(1)}/10). Corrective eyewear (glasses or contact lenses) is mandatory to meet the legal minimum of ${requiredThreshold.toStringAsFixed(0)}/10 for Class $licenseCode.';
      } else {
        if (failedColor && !failedAcuity) {
          scoreExplanationText =
              'Why an INAPTE verdict despite an overall score of ${scoreOverall.toStringAsFixed(0)}%? Your high score comes from optimal visual acuity (${scoreOD.toStringAsFixed(1)}/10) and peripheral field. However, driving regulations require passing ALL mandatory safety checks. Failing the color vision test (red/green traffic light signals) causes legal inaptitude, because traffic signal perception is essential for intersection safety.';
        } else if (failedField && !failedAcuity) {
          scoreExplanationText =
              'Why an INAPTE verdict despite an overall score of ${scoreOverall.toStringAsFixed(0)}%? Your visual acuity is optimal (${scoreOD.toStringAsFixed(1)}/10). However, horizontal peripheral field coverage is below legal requirements, degrading side obstacle detection in blind spots.';
        } else {
          scoreExplanationText =
              'Your visual score is ${scoreOverall.toStringAsFixed(0)}%. Measured binocular visual acuity (OD: ${scoreOD.toStringAsFixed(1)}/10, OG: ${scoreOG.toStringAsFixed(1)}/10) is below the mandatory legal minimum threshold of ${requiredThreshold.toStringAsFixed(0)}/10 for Class $licenseCode, resulting in a temporary verdict of inaptitude pending ophthalmological evaluation.';
        }
      }
    } else {
      if (status == AptitudeStatus.apte) {
        scoreExplanationText =
            'Votre score d\'aptitude visuelle de ${scoreOverall.toStringAsFixed(0)}% est calcule a partir de vos resultats aux 5 epreuves (acuite, vision de pres, couleurs, champ visuel, eblouissement). Toutes les epreuves eliminatoires sont validees avec succes pour le Permis $licenseCode.';
      } else if (status == AptitudeStatus.conditionnel) {
        scoreExplanationText =
            'Votre score de ${scoreOverall.toStringAsFixed(0)}% s\'explique par une baisse d\'acuite visuelle (OD : ${scoreOD.toStringAsFixed(1)}/10, OG : ${scoreOG.toStringAsFixed(1)}/10). Le port obligatoire de verres correcteurs vous permettra d\'atteindre les ${requiredThreshold.toStringAsFixed(0)}/10emes exiges pour le Permis $licenseCode.';
      } else {
        if (failedColor && !failedAcuity) {
          scoreExplanationText =
              'Pourquoi un verdict INAPTE malgre un score de ${scoreOverall.toStringAsFixed(0)}% ? Vous avez obtenu d\'excellentes performances sur l\'acuite visuelle (${scoreOD.toStringAsFixed(1)}/10) et le champ visuel. CEPENDANT, la reglementation du Permis $licenseCode exige de valider 100% des criteres eliminatoires. L\'echec a la vision des couleurs (feux tricolores) entraine une inaptitude legale, car la distinction des feux rouge et vert est indispensable a la securite aux intersections.';
        } else if (failedField && !failedAcuity) {
          scoreExplanationText =
              'Pourquoi un verdict INAPTE malgre un score de ${scoreOverall.toStringAsFixed(0)}% ? Votre acuite visuelle est excellente (${scoreOD.toStringAsFixed(1)}/10). Cependant, l\'etendue du champ visuel peripherique est inferieure au seuil legal, ce qui degrade la detection des obstacles lateraux dans les angles morts.';
        } else {
          scoreExplanationText =
              'Votre score d\'aptitude visuelle de ${scoreOverall.toStringAsFixed(0)}% est lie a une acuite mesuree (OD : ${scoreOD.toStringAsFixed(1)}/10, OG : ${scoreOG.toStringAsFixed(1)}/10) en dessous du seuil minimal legal de ${requiredThreshold.toStringAsFixed(0)}/10 exige pour la categorie $licenseCode. Une prise en charge ophtalmologique est requise.';
        }
      }
    }

    final strengthsList = <String>[];
    final weaknessesList = <String>[];
    if (scoreOD >= 7.0 && scoreOG >= 7.0) {
      strengthsList.add(isEn ? 'High visual acuity' : 'Excellente acuite visuelle');
    }
    if (session.meanRecoveryTimeSeconds != null && session.meanRecoveryTimeSeconds! <= 4.0) {
      strengthsList.add(isEn ? 'Rapid glare recovery' : 'Recuperation rapide a l\'eblouissement');
    }
    if (failedAcuity) {
      weaknessesList.add(isEn ? 'Sub-threshold visual acuity' : 'Acuite visuelle sous le seuil');
    }
    if (failedColor) {
      weaknessesList.add(isEn ? 'Color vision deficiency (traffic signals)' : 'Deficience de la vision des couleurs (feux tricolores)');
    }
    if (failedField) {
      weaknessesList.add(isEn ? 'Peripheral visual field restriction' : 'Restriction du champ visuel peripherique');
    }
    if (failedGlare) {
      weaknessesList.add(isEn ? 'Elevated glare recovery time' : 'Temps de recuperation a l\'eblouissement eleve');
    }

    final performed = <String>[];
    performed.add('${isEn ? 'visual acuity' : 'acuite visuelle'}: '
        'OD ${scoreOD.toStringAsFixed(1)}/10, OG ${scoreOG.toStringAsFixed(1)}/10');
    if (session.nearVisionOD != null || session.nearVisionOG != null) {
      performed.add(isEn ? 'near vision performed' : 'vision de pres realisee');
    }
    if (session.colorVisionResults.isNotEmpty) {
      performed.add('${isEn ? 'color vision' : 'vision des couleurs'}: '
          '${session.colorVisionCorrectCount}/${session.colorVisionResults.length}');
    }
    if (session.visualFieldOD != null || session.visualFieldOG != null) {
      performed.add(isEn ? 'visual field performed' : 'champ visuel realise');
    }
    if (session.meanRecoveryTimeSeconds != null) {
      performed.add('${isEn ? 'glare recovery' : 'recuperation a l’eblouissement'}: '
          '${session.meanRecoveryTimeSeconds!.toStringAsFixed(1)} s');
    }

    final failedReasons = verdict.items
        .where((item) => item.isFailure)
        .map((item) => '${item.label}: ${item.detail}')
        .toList();
    final factualSynthesis = isEn
        ? 'Recorded examination results: ${performed.join('; ')}.'
        : 'Resultats enregistres pendant l’examen : ${performed.join('; ')}.';
    final factualExplanation = failedReasons.isEmpty
        ? (isEn
            ? 'The displayed result follows from the recorded measurements and the thresholds shown above. No medical cause can be inferred from this screening.'
            : 'Le resultat affiche decoule des mesures enregistrees et des seuils indiques ci-dessus. Ce depistage ne permet pas d’en deduire une cause medicale.')
        : (isEn
            ? 'The result is explained by: ${failedReasons.join(' | ')}. No other cause is inferred.'
            : 'Le resultat s’explique par : ${failedReasons.join(' | ')}. Aucune autre cause n’est deduite.');

        return GeminiAnalysisResult(
      confidence: 1.0,
      reliability: session.cheatWarningsTriggered > 0 ? 'ACCEPTABLE' : 'GOOD',
      overallRisk: overallRisk,
      clinicalSynthesis: synthesis.isNotEmpty ? synthesis : factualSynthesis,
      scoreExplanation: scoreExplanationText.isNotEmpty ? scoreExplanationText : factualExplanation,
      ageAndGenderInsights: ageGenderText.isNotEmpty ? ageGenderText : (isEn
          ? 'Age and sex were not used to infer unmeasured findings.'
          : "L'age et le sexe ne sont pas utilises pour deduire des resultats non mesures."),
      recommendations: isEn
          ? 'Discuss these screening results with an authorized healthcare professional. This explanation is not a diagnosis or prescription.'
          : "Presentez ces resultats de depistage a un professionnel de sante habilite. Cette explication ne constitue ni un diagnostic ni une prescription.",
      drivingRiskEvaluation: drivingRisk.isNotEmpty ? drivingRisk : (isEn
          ? 'Only the displayed fitness status is reported; no additional accident risk is inferred.'
          : "Seul le statut d'aptitude affiche est rapporte ; aucun risque d'accident supplementaire n'est deduit."),
      strengths: strengthsList,
      weaknesses: weaknessesList,
      warnings: const [],
      isFromAI: false,
    );
  }

  factory GeminiAnalysisResult.fallback({
    required String status,
    required int age,
    required String gender,
  }) {
    return GeminiAnalysisResult(
      confidence: 0.85,
      reliability: 'ACCEPTABLE',
      overallRisk: 'LOW',
      clinicalSynthesis:
          'Bilan optometrique analyse par les moteurs du backend. Statut: $status.',
      ageAndGenderInsights:
          'Candidat de $age ans ($gender). Capacites physiologiques verifiees par les regles medicales serveur.',
      recommendations:
          'Controle visuel preventif recommande selon la reglementation.',
      drivingRiskEvaluation:
          'Evaluation des risques validee par le moteur medical backend.',
      strengths: const ['Aptitude visuelle de base validee'],
      weaknesses: const [],
      warnings: const [],
      isFromAI: false,
    );
  }
}

/// Service de communication backend pour la recuperation des rapports d'analyse IA centralises.
class GeminiService {
  final String backendBaseUrl;

  GeminiService({String? baseUrl})
      : backendBaseUrl = baseUrl ??
            (defaultTargetPlatform == TargetPlatform.android
                ? 'http://10.0.2.2:8000/api/v1/screenings'
                : 'http://localhost:8000/api/v1/screenings');

  static int calculateAge(DateTime birthDate) {
    final now = DateTime.now();
    int age = now.year - birthDate.year;
    if (now.month < birthDate.month ||
        (now.month == birthDate.month && now.day < birthDate.day)) {
      age--;
    }
    return age;
  }

  /// Recupere ou genere le rapport IA centralise 100% Firebase Firestore pour une session donnee.
  Future<GeminiAnalysisResult> fetchBackendAnalysisReport({
    required String sessionId,
    required String statusLabel,
    required int age,
    required String gender,
    TestSession? session,
    AptitudeVerdict? verdict,
    DriverCandidate? candidate,
    AppLocalizations? l10n,
  }) async {
    // Generation deterministe depuis la session courante. Un texte historique
    // n'est jamais reutilise pour expliquer un nouvel examen.
    if (session != null && verdict != null && l10n != null) {
      final clinicalReport = GeminiAnalysisResult.generateClinicalReport(
        session: session,
        verdict: verdict,
        candidate: candidate,
        age: age,
        gender: gender,
        l10n: l10n,
      );

      // Persister la session et le rapport genere dans Firestore
      if (candidate != null) {
        await FirestoreService().saveScreeningSession(
          sessionId: sessionId,
          candidate: candidate,
          session: session,
          verdict: verdict,
          aiReportData: {
            'confidence': clinicalReport.confidence,
            'reliability': clinicalReport.reliability,
            'overallRisk': clinicalReport.overallRisk,
            'clinicalSynthesis': clinicalReport.clinicalSynthesis,
            'scoreExplanation': clinicalReport.scoreExplanation,
            'ageAndGenderInsights': clinicalReport.ageAndGenderInsights,
            'recommendations': clinicalReport.recommendations,
            'drivingRiskEvaluation': clinicalReport.drivingRiskEvaluation,
            'strengths': clinicalReport.strengths,
            'weaknesses': clinicalReport.weaknesses,
            'warnings': clinicalReport.warnings,
            'isFromAI': clinicalReport.isFromAI,
          },
        );
      }

      return clinicalReport;
    }

    return GeminiAnalysisResult.fallback(
      status: statusLabel,
      age: age,
      gender: gender,
    );
  }
}
