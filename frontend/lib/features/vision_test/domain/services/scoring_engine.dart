import '../../../../l10n/app_localizations.dart';
import '../entities/driver_candidate.dart';
import '../entities/test_entities.dart';
import '../entities/vision_thresholds.dart';

/// Verdict réglementaire d'aptitude (APTE / CONDITIONNEL / INAPTE).
class AptitudeVerdict {
  final AptitudeStatus status;
  final List<VerdictItem> items;
  final bool needsCorrection;

  const AptitudeVerdict({
    required this.status,
    required this.items,
    this.needsCorrection = false,
  });

  /// Génère la mention « Défaut soumis à une correction ophtalmique ».
  String correctionMention([AppLocalizations? l10n]) => (l10n != null && l10n.localeName.startsWith('en'))
      ? 'Defect subject to mandatory ophthalmic correction prior to certificate issuance.'
      : 'Défaut soumis à une correction ophtalmique obligatoire avant délivrance du certificat.';

  bool get isEligible => status != AptitudeStatus.inapte;

  String statusLabel([AppLocalizations? l10n]) {
    if (l10n != null) {
      switch (status) {
        case AptitudeStatus.apte:
          return l10n.statutApteUpper;
        case AptitudeStatus.conditionnel:
          return l10n.statutConditionnelUpper;
        case AptitudeStatus.inapte:
          return l10n.statutInapteUpper;
      }
    }
    switch (status) {
      case AptitudeStatus.apte:
        return 'APTE';
      case AptitudeStatus.conditionnel:
        return 'CONDITIONNEL';
      case AptitudeStatus.inapte:
        return 'INAPTE';
    }
  }
}

/// Élément de motivation du verdict.
class VerdictItem {
  final String code;
  final String label;
  final String detail;
  final bool compliant;
  final bool correctable;

  const VerdictItem({
    required this.code,
    required this.label,
    required this.detail,
    required this.compliant,
    this.correctable = false,
  });

  bool get isFailure => !compliant;

  Map<String, dynamic> toJson() => {
        'code': code,
        'label': label,
        'detail': detail,
        'compliant': compliant,
        'correctable': correctable,
      };
}

/// Moteur de calcul du score d'aptitude intégré.
class ScoringEngine {
  const ScoringEngine();

  static const double acuityCorrectableTolerance = 0.10;
  static const double fieldSevereThresholdRatio = 0.90;

  AptitudeVerdict evaluate({
    required TestSession session,
    required DriverCandidate candidate,
    AppLocalizations? l10n,
  }) {
    final items = <VerdictItem>[];
    var needsCorrection = false;
    final isEn = l10n != null && l10n.localeName.startsWith('en');

    _evalAcuity(session, candidate, items, (c) => needsCorrection = needsCorrection || c, isEn);
    _evalNearVision(session, items, (c) => needsCorrection = needsCorrection || c, isEn);
    _evalVisualField(session, candidate, items, isEn);
    _evalColorVision(session, items, isEn);
    _evalGlareRecovery(session, items, isEn);

    final hardFail = items.any((i) => i.isFailure && !i.correctable);
    final anyFail = items.any((i) => i.isFailure);

    final status = hardFail
        ? AptitudeStatus.inapte
        : anyFail
            ? AptitudeStatus.conditionnel
            : AptitudeStatus.apte;

    return AptitudeVerdict(
      status: status,
      items: items,
      needsCorrection: needsCorrection,
    );
  }

  // ── Acuité visuelle subjective ──────────────────────────────────────────
  void _evalAcuity(
    TestSession session,
    DriverCandidate candidate,
    List<VerdictItem> items,
    void Function(bool) setCorrection,
    bool isEn,
  ) {
    final license = candidate.licenseClassTargeted;
    final usedLowVision = session.lowVisionOD != null || session.lowVisionOG != null;

    if (usedLowVision) {
      items.add(VerdictItem(
        code: 'AV/BASSE',
        label: isEn ? 'Visual Acuity (Low Vision)' : 'Acuité visuelle (basse vision PL/CD/MD)',
        detail: isEn
            ? 'Switch to low vision protocol (insufficient visual acuity) — inability for driving fitness.'
            : 'Passage en protocole de basse vision (acuité visuelle insuffisante) — incapacité d\'aptitude à la conduite.',
        compliant: false,
        correctable: false,
      ));
      return;
    }

    final od = session.measuredAcuityOD;
    final og = session.measuredAcuityOG;
    final best = od >= og ? od : og;
    final worst = od < og ? od : og;

    final monophtalmie = candidate.isMonophtalmie;
    double requiredBest;
    double requiredWorst;
    var strict = false;
    if (monophtalmie) {
      if (license.isHeavy) {
        requiredBest = VisionThresholds.heavyAcuityBestEyeMin;
        requiredWorst = VisionThresholds.heavyAcuityWorstEyeMin;
      } else {
        requiredBest = VisionThresholds.lightMonophtalmieMin;
        requiredWorst = VisionThresholds.lightMonophtalmieMin;
        strict = true;
      }
    } else {
      requiredBest = VisionThresholds.acuityMinForEye(license: license, bestEye: true);
      requiredWorst = VisionThresholds.acuityMinForEye(license: license, bestEye: false);
    }

    final bestCompliant = strict ? best > requiredBest : best >= requiredBest;
    final worstCompliant = strict ? worst > requiredWorst : worst >= requiredWorst;

    String detail;
    final compliant = bestCompliant && worstCompliant;
    final label = isEn ? 'Visual Acuity' : 'Acuité visuelle';

    if (compliant) {
      if (monophtalmie) {
        detail = isEn
            ? 'Single eye ${best.toStringAsFixed(2)} ${strict ? '>' : '≥'} standard ${license.isHeavy ? '8/10' : '6/10'} (monophthalmos).'
            : 'Œil unique ${best.toStringAsFixed(2)} ${strict ? '>' : '≥'} norme ${license.isHeavy ? '8/10' : '6/10'} (monophtalmie).';
      } else {
        detail = isEn
            ? 'Best eye ${best.toStringAsFixed(2)} — worst eye ${worst.toStringAsFixed(2)} ≥ standard ${license.isHeavy ? '8/10 and 5/10' : '5/10'}.'
            : 'Meilleur œil ${best.toStringAsFixed(2)} — œil le moins bon ${worst.toStringAsFixed(2)} ≥ norme ${license.isHeavy ? '8/10 et 5/10' : '5/10'}.';
      }
    } else {
      final belowBest = requiredBest - best;
      final correctable = belowBest <= acuityCorrectableTolerance;
      if (monophtalmie) {
        detail = isEn
            ? 'Single eye ${best.toStringAsFixed(2)} below standard ${strict ? '> 6/10' : '≥ 8/10'} (monophthalmos) — ${correctable ? 'correctable drop' : 'non-correctable deficit'}.'
            : 'Œil unique ${best.toStringAsFixed(2)} sous la norme ${strict ? '> 6/10' : '≥ 8/10'} (monophtalmie) — ${correctable ? 'baisse corrigeable' : 'déficit non corrigeable'}.';
      } else {
        detail = isEn
            ? 'Best eye ${best.toStringAsFixed(2)} — worst eye ${worst.toStringAsFixed(2)} (${correctable ? 'correctable drop' : 'non-correctable deficit'}).'
            : 'Meilleur œil ${best.toStringAsFixed(2)} — œil le moins bon ${worst.toStringAsFixed(2)} (${correctable ? 'baisse corrigeable' : 'déficit non corrigeable'}).';
      }
      setCorrection(correctable);
      items.add(VerdictItem(
        code: 'AV',
        label: label,
        detail: detail,
        compliant: false,
        correctable: correctable,
      ));
      return;
    }

    items.add(VerdictItem(code: 'AV', label: label, detail: detail, compliant: true));
  }

  // ── Vision de près (VB/VP, Parinaud 2) ─────────────────────────────────
  void _evalNearVision(
    TestSession session,
    List<VerdictItem> items,
    void Function(bool) setCorrection,
    bool isEn,
  ) {
    final od = session.nearVisionOD;
    final og = session.nearVisionOG;
    final label = isEn ? 'Near Vision (P2)' : 'Vision de près (P2)';
    if (od == null && og == null) {
      items.add(VerdictItem(
        code: 'VP',
        label: label,
        detail: isEn ? 'Test not performed — evaluated as compliant.' : 'Test non réalisé — évalué comme conforme.',
        compliant: true,
      ));
      return;
    }
    final odPass = od?.allPassed ?? true;
    final ogPass = og?.allPassed ?? true;
    if (odPass && ogPass) {
      items.add(VerdictItem(
        code: 'VP',
        label: label,
        detail: isEn ? 'Parinaud 2 optotypes read OD and OG.' : 'Optotypes Parinaud 2 lus OD et OG.',
        compliant: true,
      ));
    } else {
      items.add(VerdictItem(
        code: 'VP',
        label: label,
        detail: isEn ? 'Parinaud 2 failure — near correction required.' : 'Échec Parinaud 2 — correction de près requise.',
        compliant: false,
        correctable: true,
      ));
      setCorrection(true);
    }
  }

  // ── Champ visuel (VB/CV) ───────────────────────────────────────────────
  void _evalVisualField(
    TestSession session,
    DriverCandidate candidate,
    List<VerdictItem> items,
    bool isEn,
  ) {
    final license = candidate.licenseClassTargeted;
    final od = session.visualFieldOD;
    final og = session.visualFieldOG;
    final defaultLabel = isEn ? 'Visual Field' : 'Champ visuel';
    if (od == null && og == null) {
      items.add(VerdictItem(
        code: 'CV',
        label: defaultLabel,
        detail: isEn ? 'Test not performed — evaluated as compliant.' : 'Test non réalisé — évalué comme conforme.',
        compliant: true,
      ));
      return;
    }

    final hMin = VisionThresholds.fieldHorizontalMin(license);
    final vMin = VisionThresholds.fieldVerticalMin(license);
    final severeH = hMin * fieldSevereThresholdRatio;

    final checks = <(String, String)>[
      if (od != null) ('OD', 'OD'),
      if (og != null) ('OG', 'OG'),
    ];

    for (final (code, eye) in checks) {
      final r = code == 'OD' ? od! : og!;
      final compliant = r.isCompliant(license);
      final label = isEn ? 'Visual Field $eye' : 'Champ visuel $eye';
      if (compliant) {
        items.add(VerdictItem(
          code: 'CV',
          label: label,
          detail: '${r.horizontalExtentDeg}° horizontal, ${r.verticalUpDeg}°/+${r.verticalDownDeg}° ≥ $hMin°/±$vMin°. (${r.reliabilityStatus.label})',
          compliant: true,
        ));
      } else if (r.horizontalExtentDeg < severeH) {
        items.add(VerdictItem(
          code: 'CV',
          label: label,
          detail: isEn
              ? 'Severe constriction (${r.horizontalExtentDeg}° < ${severeH.toInt()}°) — non-correctable impairment. (${r.reliabilityStatus.label})'
              : 'Rétrécissement sévère (${r.horizontalExtentDeg}° < ${severeH.toInt()}°) — amputation non améliorable. (${r.reliabilityStatus.label})',
          compliant: false,
        ));
      } else {
        items.add(VerdictItem(
          code: 'CV',
          label: label,
          detail: isEn
              ? 'Field ${r.horizontalExtentDeg}° below standard $hMin° — performance drop. (${r.reliabilityStatus.label})'
              : 'Champ ${r.horizontalExtentDeg}° inférieur à la norme $hMin° — baisse de performance. (${r.reliabilityStatus.label})',
          compliant: false,
          correctable: true,
        ));
      }

      if (!r.isReliable) {
        items.add(VerdictItem(
          code: 'CV/FIABILITE',
          label: isEn ? 'Visual Field Reliability $eye' : 'Fiabilité Champ Visuel $eye',
          detail: isEn
              ? 'Unreliable test (${r.fixationLosses} fixation losses, ${r.falsePositives} FP, ${r.falseNegatives} FN) — Re-test recommended.'
              : 'Test non fiable (${r.fixationLosses} pertes de fixation, ${r.falsePositives} FP, ${r.falseNegatives} FN) — Test à refaire.',
          compliant: false,
          correctable: true,
        ));
      }
    }
  }

  // ── Vision des couleurs ────────────────────────────────────────────────
  void _evalColorVision(
    TestSession session,
    List<VerdictItem> items,
    bool isEn,
  ) {
    final label = isEn ? 'Color Vision' : 'Vision des couleurs';
    if (session.colorVisionResults.isEmpty) {
      items.add(VerdictItem(
        code: 'COULEUR',
        label: label,
        detail: isEn ? 'Test not performed — evaluated as compliant.' : 'Test non réalisé — évalué comme conforme.',
        compliant: true,
      ));
      return;
    }

    final targets = session.colorVisionResults;
    final allCorrect = targets.every((t) => t.isCorrect);
    if (allCorrect) {
      items.add(VerdictItem(
        code: 'COULEUR',
        label: label,
        detail: isEn ? 'Red / green / amber discrimination correct.' : 'Discrimination rouge / vert / ambre correcte.',
        compliant: true,
      ));
      return;
    }

    final failedRed = targets.any((t) => t.target == ColorTarget.red && !t.isCorrect);
    final failedGreen = targets.any((t) => t.target == ColorTarget.green && !t.isCorrect);

    if (failedRed || failedGreen) {
      items.add(VerdictItem(
        code: 'COULEUR',
        label: label,
        detail: isEn
            ? 'Severe ${failedRed ? "red" : "green"} deficiency — traffic lights indistinguishable.'
            : 'Déficience ${failedRed ? 'rouge' : 'verte'} sévère — feux tricolores non distinguables.',
        compliant: false,
      ));
    } else {
      items.add(VerdictItem(
        code: 'COULEUR',
        label: label,
        detail: isEn
            ? 'Deficiency limited to amber perception — minor drop.'
            : 'Déficience limitée à la perception de l\'ambre — baisse mineure.',
        compliant: false,
        correctable: true,
      ));
    }
  }

  // ── Éblouissement / temps de récupération ──────────────────────────────
  void _evalGlareRecovery(TestSession session, List<VerdictItem> items, bool isEn) {
    final results = session.glareRecoveryResults;
    final label = isEn ? 'Glare / Recovery Time' : 'Éblouissement / TR';
    if (results.isEmpty) {
      items.add(VerdictItem(
        code: 'TR',
        label: label,
        detail: isEn ? 'Test not performed — evaluated as compliant.' : 'Test non réalisé — évalué comme conforme.',
        compliant: true,
      ));
      return;
    }

    final allCompliant = results.every((r) => r.isCompliant);
    if (allCompliant) {
      final mean = session.meanRecoveryTimeSeconds;
      items.add(VerdictItem(
        code: 'TR',
        label: label,
        detail: isEn
            ? 'Mean recovery time ${mean?.toStringAsFixed(1)} s ≤ 30 s, target read correctly.'
            : 'Temps de récupération moyen ${mean?.toStringAsFixed(1)} s ≤ 30 s, cible relue correctement.',
        compliant: true,
      ));
    } else {
      final over30 = results.where((r) => !r.isCompliant).length;
      items.add(VerdictItem(
        code: 'TR',
        label: label,
        detail: isEn
            ? '$over30 trial(s) exceeding 30 s — recovery too slow, night glare risk.'
            : '$over30 essai(s) dépassant 30 s — récupération trop lente, risque de rayonnement nocturne.',
        compliant: false,
      ));
    }
  }
}
