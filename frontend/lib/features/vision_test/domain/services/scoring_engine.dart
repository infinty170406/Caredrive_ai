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
  String get correctionMention =>
      'Défaut soumis à une correction ophtalmique obligatoire avant délivrance du certificat.';

  bool get isEligible => status != AptitudeStatus.inapte;

  String get statusLabel {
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
}

/// Moteur de calcul du score d'aptitude intégré.
///
/// Agrège l'ensemble des protocoles (Acuité / Basse Vision, Vision de Près,
/// Champ Visuel, Vision des couleurs, Éblouissement/TR) en un verdict
/// réglementaire à 3 états, en appliquant les seuils du barème camerounais :
///   Léger (A, B) : AV ≥ 5/10 binoculaire (œil unique > 6/10 si monophtalmie),
///                  champ ≥ 120° / 15°, discrimination feux tricolores, TR ≤ 30 s.
///   Lourd (C, D, E) : AV ≥ 8/10 (meilleur œil) ET ≥ 5/10 (œil le moins bon),
///                     champ ≥ 150° / 20°, pas d'anomalie chromatique majeure,
///                     TR ≤ 30 s.
class ScoringEngine {
  const ScoringEngine();

  /// Marge de tolérance d'acuité (décimale) pour qualifier une baisse de
  /// performance comme correctable (CONDITIONNEL) plutôt qu'INAPTE.
  static const double acuityCorrectableTolerance = 0.10;

  /// Seuil de gravité du rétrécissement du champ visuel : en dessous de 90 %
  /// de la norme, le déficit est jugé non améliorable → INAPTE.
  static const double fieldSevereThresholdRatio = 0.90;

  AptitudeVerdict evaluate({
    required TestSession session,
    required DriverCandidate candidate,
  }) {
    final items = <VerdictItem>[];
    var needsCorrection = false;

    _evalAcuity(session, candidate, items, (c) => needsCorrection = needsCorrection || c);
    _evalNearVision(session, items, (c) => needsCorrection = needsCorrection || c);
    _evalVisualField(session, candidate, items);
    _evalColorVision(session, items);
    _evalGlareRecovery(session, items);

    // Verdict global : la moindre non-conformité non corrigeable → INAPTE ;
    // sinon toute baisse de performance → CONDITIONNEL ; sinon APTE.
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
  ) {
    final license = candidate.licenseClassTargeted;
    final usedLowVision = session.lowVisionOD != null || session.lowVisionOG != null;

    // Bascule basse vision activée : disqualification automatique pour la conduite.
    if (usedLowVision) {
      items.add(const VerdictItem(
        code: 'AV/BASSE',
        label: 'Acuité visuelle (basse vision PL/CD/MD)',
        detail: 'Passage en protocole de basse vision (acuité visuelle insuffisante) — incapacité d\'aptitude à la conduite.',
        compliant: false,
        correctable: false,
      ));
      return;
    }

    final od = session.measuredAcuityOD;
    final og = session.measuredAcuityOG;
    final best = od >= og ? od : og;
    final worst = od < og ? od : og;

    // Monophtalmie : un seul œil fonctionnel. Le barème impose un seuil
    // relevé sur cet œil unique — > 6/10 pour le léger, ≥ 8/10 pour le lourd.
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
        strict = true; // œil unique > 6/10
      }
    } else {
      requiredBest = VisionThresholds.acuityMinForEye(license: license, bestEye: true);
      requiredWorst = VisionThresholds.acuityMinForEye(license: license, bestEye: false);
    }

    final bestCompliant = strict ? best > requiredBest : best >= requiredBest;
    final worstCompliant = strict ? worst > requiredWorst : worst >= requiredWorst;

    String detail;
    final compliant = bestCompliant && worstCompliant;

    if (compliant) {
      if (monophtalmie) {
        detail = 'Œil unique ${best.toStringAsFixed(2)} '
            '${strict ? '>' : '≥'} norme ${license.isHeavy ? '8/10' : '6/10'} (monophtalmie).';
      } else {
        detail = 'Meilleur œil ${best.toStringAsFixed(2)} — œil le moins bon ${worst.toStringAsFixed(2)} '
            '≥ norme ${license.isHeavy ? '8/10 et 5/10' : '5/10'}.';
      }
    } else {
      final belowBest = requiredBest - best;
      final correctable = belowBest <= acuityCorrectableTolerance;
      detail = monophtalmie
          ? 'Œil unique ${best.toStringAsFixed(2)} sous la norme '
              '${strict ? '> 6/10' : '≥ 8/10'} (monophtalmie) — '
              '${correctable ? 'baisse corrigeable' : 'déficit non corrigeable'}.'
          : 'Meilleur œil ${best.toStringAsFixed(2)} — œil le moins bon ${worst.toStringAsFixed(2)} '
              '(${correctable ? 'baisse corrigeable' : 'déficit non corrigeable'}).';
      setCorrection(correctable);
      items.add(VerdictItem(
        code: 'AV',
        label: 'Acuité visuelle',
        detail: detail,
        compliant: false,
        correctable: correctable,
      ));
      return;
    }

    items.add(VerdictItem(code: 'AV', label: 'Acuité visuelle', detail: detail, compliant: true));
  }

  // ── Vision de près (VB/VP, Parinaud 2) ─────────────────────────────────
  void _evalNearVision(
    TestSession session,
    List<VerdictItem> items,
    void Function(bool) setCorrection,
  ) {
    final od = session.nearVisionOD;
    final og = session.nearVisionOG;
    if (od == null && og == null) {
      items.add(const VerdictItem(
        code: 'VP',
        label: 'Vision de près (P2)',
        detail: 'Test non réalisé — évalué comme conforme.',
        compliant: true,
      ));
      return;
    }
    final odPass = od?.allPassed ?? true;
    final ogPass = og?.allPassed ?? true;
    if (odPass && ogPass) {
      items.add(const VerdictItem(
        code: 'VP',
        label: 'Vision de près (P2)',
        detail: 'Optotypes Parinaud 2 lus OD et OG.',
        compliant: true,
      ));
    } else {
      items.add(const VerdictItem(
        code: 'VP',
        label: 'Vision de près (P2)',
        detail: 'Échec Parinaud 2 — correction de près requise.',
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
  ) {
    final license = candidate.licenseClassTargeted;
    final od = session.visualFieldOD;
    final og = session.visualFieldOG;
    if (od == null && og == null) {
      items.add(const VerdictItem(
        code: 'CV',
        label: 'Champ visuel',
        detail: 'Test non réalisé — évalué comme conforme.',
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
      if (compliant) {
        items.add(VerdictItem(
          code: 'CV',
          label: 'Champ visuel $eye',
          detail: '${r.horizontalExtentDeg}° horizontal, ${r.verticalUpDeg}°/+${r.verticalDownDeg}° ≥ $hMin°/±$vMin°.',
          compliant: true,
        ));
      } else if (r.horizontalExtentDeg < severeH) {
        items.add(VerdictItem(
          code: 'CV',
          label: 'Champ visuel $eye',
          detail: 'Rétrécissement sévère (${r.horizontalExtentDeg}° < ${severeH.toInt()}°) — amputation non améliorable.',
          compliant: false,
        ));
      } else {
        items.add(VerdictItem(
          code: 'CV',
          label: 'Champ visuel $eye',
          detail: 'Champ ${r.horizontalExtentDeg}° inférieur à la norme $hMin° — baisse de performance.',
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
  ) {
    if (session.colorVisionResults.isEmpty) {
      items.add(const VerdictItem(
        code: 'COULEUR',
        label: 'Vision des couleurs',
        detail: 'Test non réalisé — évalué comme conforme.',
        compliant: true,
      ));
      return;
    }

    final targets = session.colorVisionResults;
    final allCorrect = targets.every((t) => t.isCorrect);
    if (allCorrect) {
      items.add(const VerdictItem(
        code: 'COULEUR',
        label: 'Vision des couleurs',
        detail: 'Discrimination rouge / vert / ambre correcte.',
        compliant: true,
      ));
      return;
    }

    // Identification des cibles échouées.
    final failedRed = targets.any((t) => t.target == ColorTarget.red && !t.isCorrect);
    final failedGreen = targets.any((t) => t.target == ColorTarget.green && !t.isCorrect);

    if (failedRed || failedGreen) {
      // Anomalie portant sur le rouge ou le vert : feux tricolores
      // non distinguables → critère réglementaire non satisfait (art. du
      // barème : absence d'anomalie majeure exigée pour toutes catégories).
      items.add(VerdictItem(
        code: 'COULEUR',
        label: 'Vision des couleurs',
        detail: 'Déficience ${failedRed ? 'rouge' : 'verte'} sévère — feux tricolores non distinguables.',
        compliant: false,
      ));
    } else {
      // Déficience limitée à l'ambre (tritanopie partielle) → baisse mineure.
      items.add(const VerdictItem(
        code: 'COULEUR',
        label: 'Vision des couleurs',
        detail: 'Déficience limitée à la perception de l\'ambre — baisse mineure.',
        compliant: false,
        correctable: true,
      ));
    }
  }

  // ── Éblouissement / temps de récupération ──────────────────────────────
  void _evalGlareRecovery(TestSession session, List<VerdictItem> items) {
    final results = session.glareRecoveryResults;
    if (results.isEmpty) {
      items.add(const VerdictItem(
        code: 'TR',
        label: 'Éblouissement / TR',
        detail: 'Test non réalisé — évalué comme conforme.',
        compliant: true,
      ));
      return;
    }

    final allCompliant = results.every((r) => r.isCompliant);
    if (allCompliant) {
      final mean = session.meanRecoveryTimeSeconds;
      items.add(VerdictItem(
        code: 'TR',
        label: 'Éblouissement / TR',
        detail: 'Temps de récupération moyen ${mean?.toStringAsFixed(1)} s ≤ 30 s, cible relue correctement.',
        compliant: true,
      ));
    } else {
      final over30 = results.where((r) => !r.isCompliant).length;
      items.add(VerdictItem(
        code: 'TR',
        label: 'Éblouissement / TR',
        detail: '$over30 essai(s) dépassant 30 s — récupération trop lente, risque de rayonnement nocturne.',
        compliant: false,
      ));
    }
  }
}
