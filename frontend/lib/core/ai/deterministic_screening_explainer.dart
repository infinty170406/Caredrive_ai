import 'screening_explanation_models.dart';

/// Générateur d'explications déterministes, 100% hors-ligne, factuelles et conformes.
/// Utilisé par défaut en mode sécurisé ou en fallback automatique si l'appel IA échoue
/// ou est invalidé par le FactualScreeningValidator.
class DeterministicScreeningExplainer {
  static ScreeningExplanationResponse explain({
    required ScreeningExplanationInput input,
    String? fallbackReason,
  }) {
    final isEn = input.language.toLowerCase().startsWith('en');
    final isDetailed = input.detailLevel == ExplanationDetailLevel.detailed;

    // 1. Synthèse pédagogique
    final pedagogicalSummary = _buildSummary(input, isEn, isDetailed);

    // 2. Pourquoi ce résultat (tests réalisés)
    final whyList = input.performedTests
        .map((t) => _buildWhyItem(t, input.licenseClass, isEn))
        .toList();

    // 3. Tests non réalisés
    final unperformedList = input.unperformedTests
        .map((u) => _buildUnperformedItem(u, isEn))
        .toList();

    // 4. Implications pour la sécurité routière
    final safetyList = _buildSafetyImplications(input, isEn);

    // 5. Recommandations neutres et factuelles
    final recsList = _buildRecommendations(input, isEn);

    // 6. Note de fiabilité
    final reliabilityNote = _buildReliabilityNote(input.reliability, isEn);

    // 7. Glossaire pédagogique
    final glossary = _buildGlossary(input, isEn);

    return ScreeningExplanationResponse(
      sessionId: input.sessionId,
      verdictStatus: input.verdictStatus,
      source: ExplanationSource.deterministicFallback,
      pedagogicalSummary: pedagogicalSummary,
      whyThisResult: whyList,
      unperformedExplanations: unperformedList,
      roadSafetyImplications: safetyList,
      recommendations: recsList,
      reliabilityNote: reliabilityNote,
      glossary: glossary,
      rejectionReason: fallbackReason,
    );
  }

  static String _buildSummary(ScreeningExplanationInput input, bool isEn, bool isDetailed) {
    final status = input.verdictStatus.toUpperCase();
    final license = input.licenseClass;
    final scoreStr = input.overallScore.toStringAsFixed(0);

    if (isEn) {
      if (status == 'APTE') {
        return isDetailed
            ? 'Based on the deterministic evaluation rules for Class $license, all performed mandatory visual tests satisfy the regulatory thresholds (overall score: $scoreStr%). Your measured visual performance meets the current driving criteria.'
            : 'All tested visual parameters meet regulatory requirements for driving (Class $license).';
      } else if (status == 'CONDITIONNEL') {
        return isDetailed
            ? 'Your visual screening indicates a conditional aptitude (score: $scoreStr%). Your visual acuity requires mandatory corrective lenses (glasses or contact lenses) while driving to reach the required legal threshold.'
            : 'Conditional aptitude: mandatory wearing of corrective lenses while driving to satisfy safety standards.';
      } else if (status == 'INAPTE') {
        return isDetailed
            ? 'One or more mandatory screening parameters do not meet the minimum regulatory thresholds for Class $license (score: $scoreStr%). A comprehensive medical eye examination with a qualified specialist is required.'
            : 'At least one mandatory visual parameter is below the regulatory driving threshold.';
      } else {
        return isDetailed
            ? 'The screening session is incomplete. Some mandatory tests were not completed, preventing a definitive aptitude assessment for Class $license.'
            : 'Incomplete examination: some required visual tests were not performed.';
      }
    } else {
      if (status == 'APTE') {
        return isDetailed
            ? 'Selon les règles réglementaires pour le permis $license, l\'ensemble des épreuves visuelles obligatoires réalisées satisfait aux seuils légaux (score global : $scoreStr%). Vos capacités visuelles mesurées sont conformes.'
            : 'Tous les paramètres visuels testés respectent les exigences réglementaires pour la conduite (Permis $license).';
      } else if (status == 'CONDITIONNEL') {
        return isDetailed
            ? 'Votre dépistage conclut à une aptitude conditionnelle (score : $scoreStr%). Vos mesures d\'acuité visuelle nécessitent le port obligatoire de verres correcteurs (lunettes ou lentilles) au volant pour atteindre le seuil légal.'
            : 'Aptitude conditionnelle : port obligatoire de verres correcteurs au volant pour satisfaire aux normes de sécurité.';
      } else if (status == 'INAPTE') {
        return isDetailed
            ? 'Au moins une épreuve éliminatoire du dépistage est inférieure au seuil réglementaire exigé pour la catégorie $license (score : $scoreStr%). Une consultation spécialisée auprès d\'un professionnel de la vision est indispensable.'
            : 'Au moins un paramètre visuel est inférieur au seuil réglementaire de conduite.';
      } else {
        return isDetailed
            ? 'Le protocole de dépistage est incomplet. Certaines épreuves requises n\'ont pas été menées à leur terme, ce qui ne permet pas d\'établir un verdict d\'aptitude pour le permis $license.'
            : 'Examen incomplet : des épreuves visuelles obligatoires n\'ont pas été réalisées.';
      }
    }
  }

  static WhyThisResultItem _buildWhyItem(PerformedTestInput test, String license, bool isEn) {
    final tName = _formatTestName(test.testType, isEn);
    final status = test.passed ? 'pass' : 'fail';

    String obs = '';
    String expl = '';

    if (test.testType.contains('acuity')) {
      final od = test.metrics['od'] ?? test.metrics['scoreOD'] ?? '-';
      final og = test.metrics['og'] ?? test.metrics['scoreOG'] ?? '-';
      obs = isEn ? 'Measured visual acuity: Right Eye: $od/10, Left Eye: $og/10.' : 'Acuité visuelle mesurée : Œil droit : $od/10, Œil gauche : $og/10.';
      expl = test.passed
          ? (isEn ? 'Visual acuity meets or exceeds the regulatory minimum.' : 'L\'acuité visuelle satisfait au seuil minimal réglementaire.')
          : (isEn ? 'Visual acuity is below the regulatory driving minimum.' : 'L\'acuité visuelle mesurée est sous le seuil minimal réglementaire.');
    } else if (test.testType.contains('color')) {
      final correct = test.metrics['correct'] ?? test.metrics['score'] ?? '-';
      final total = test.metrics['total'] ?? '-';
      obs = isEn ? 'Traffic light colors identification: $correct/$total correct.' : 'Identification des feux tricolores : $correct/$total réponses exactes.';
      expl = test.passed
          ? (isEn ? 'Correct discrimination of traffic light signals.' : 'Distinction correcte des signaux lumineux tricolores.')
          : (isEn ? 'Difficulty distinguishing traffic light color signals.' : 'Difficulté de distinction des signaux lumineux de feux tricolores.');
    } else if (test.testType.contains('field')) {
      obs = isEn ? 'Horizontal and vertical peripheral detection evaluated.' : 'Détection périphérique horizontale et verticale évaluée.';
      expl = test.passed
          ? (isEn ? 'Peripheral visual field coverage satisfies regulatory safety standards.' : 'L\'étendue du champ visuel périphérique est conforme aux normes de sécurité.')
          : (isEn ? 'Peripheral field coverage is below the required regulatory angle.' : 'L\'étendue du champ visuel est inférieure au seuil angulaire requis.');
    } else if (test.testType.contains('glare')) {
      final recovery = test.metrics['recoverySeconds'] ?? test.metrics['meanRecovery'] ?? '-';
      obs = isEn ? 'Photostress recovery time: $recovery s.' : 'Temps de récupération après éblouissement : $recovery s.';
      expl = test.passed
          ? (isEn ? 'Visual recovery duration is within standard safety limits.' : 'Le délai de récupération visuelle se situe dans les limites normales.')
          : (isEn ? 'Prolonged visual recovery time observed after bright light exposure.' : 'Délai de récupération visuelle prolongé après exposition à une lumière vive.');
    } else if (test.testType.contains('near')) {
      obs = isEn ? 'Near vision reading card completed.' : 'Test de lecture en vision de près complété.';
      expl = test.passed
          ? (isEn ? 'Near vision resolution is adequate.' : 'La vision de près est adéquate pour la lecture des informations de bord.')
          : (isEn ? 'Difficulty resolving near visual optotypes.' : 'Difficulté à distinguer les optotypes en vision rapprochée.');
    } else {
      obs = isEn ? 'Test completed.' : 'Épreuve réalisée.';
      expl = test.passed ? (isEn ? 'Meets threshold.' : 'Conforme au seuil.') : (isEn ? 'Below threshold.' : 'Inférieur au seuil.');
    }

    return WhyThisResultItem(
      testName: tName,
      status: status,
      patientObservation: obs,
      regulatoryThreshold: test.threshold.isNotEmpty ? test.threshold : (isEn ? 'Category $license standard' : 'Norme Permis $license'),
      plainLanguageExplanation: expl,
    );
  }

  static NotPerformedItem _buildUnperformedItem(String testType, bool isEn) {
    final name = _formatTestName(testType, isEn);
    return NotPerformedItem(
      testName: name,
      reasonNotEvaluated: isEn
          ? 'This test was skipped or not completed during the screening sequence.'
          : 'Cette épreuve n\'a pas été réalisée ou a été interrompue durant le protocole.',
      consequence: isEn
          ? 'Cannot be marked as passed. Regulatory aptitude requires all mandatory tests.'
          : 'Ne peut pas être comptabilisé comme validé. La réglementation exige l\'ensemble des épreuves obligatoires.',
    );
  }

  static List<String> _buildSafetyImplications(ScreeningExplanationInput input, bool isEn) {
    final items = <String>[];
    for (final t in input.performedTests) {
      if (t.testType.contains('acuity')) {
        items.add(isEn
            ? 'Visual acuity ensures timely recognition of road signs, pedestrians, and obstacles at distance.'
            : 'L\'acuité visuelle garantit la perception nette et anticipée des panneaux de signalisation, piétons et obstacles à distance.');
      } else if (t.testType.contains('field')) {
        items.add(isEn
            ? 'Peripheral visual field enables detection of vehicles in adjacent lanes, blind spots, and pedestrians entering the road.'
            : 'Le champ visuel périphérique permet de repérer les véhicules latéraux, les angles morts et les usagers abordant la chaussée.');
      } else if (t.testType.contains('glare')) {
        items.add(isEn
            ? 'Glare recovery is essential during night driving when encountering oncoming high beams or sudden lighting transitions.'
            : 'La résistance à l\'éblouissement est déterminante pour la conduite de nuit face aux projecteurs et lors des sorties de tunnel.');
      } else if (t.testType.contains('color')) {
        items.add(isEn
            ? 'Color discrimination ensures prompt and unambiguous interpretation of traffic lights and danger markers.'
            : 'La vision des couleurs assure l\'identification sans hésitation des feux tricolores et balises de travaux.');
      } else if (t.testType.contains('near')) {
        items.add(isEn
            ? 'Near vision allows quick, effortless reading of dashboard indicators, speedometer, and navigation displays.'
            : 'La vision de près permet une lecture rapide des indicateurs du tableau de bord et des écrans d\'assistance à la conduite.');
      }
    }
    return items;
  }

  static List<String> _buildRecommendations(ScreeningExplanationInput input, bool isEn) {
    final items = <String>[];
    final status = input.verdictStatus.toUpperCase();

    if (status == 'APTE') {
      items.add(isEn
          ? 'Maintain routine preventive vision check-ups according to health guidelines.'
          : 'Maintenez un suivi visuel préventif régulier auprès de votre professionnel de santé.');
      items.add(isEn
          ? 'If you experience fatigue or vision changes, seek an eye care consultation.'
          : 'En cas de fatigue visuelle inhabituelle ou de changement de perception, réalisez un contrôle.');
    } else if (status == 'CONDITIONNEL') {
      items.add(isEn
          ? 'Always wear prescribed corrective lenses (glasses or contact lenses) when operating a motor vehicle.'
          : 'Portez systématiquement vos verres correcteurs (lunettes ou lentilles) au volant.');
      items.add(isEn
          ? 'Consult an optometrist or ophthalmologist to confirm or update your optical correction.'
          : 'Consultez un ophtalmologiste ou opticien pour faire vérifier ou ajuster votre correction optique.');
    } else {
      items.add(isEn
          ? 'Schedule an appointment with an eye care specialist (ophthalmologist) for a comprehensive examination.'
          : 'Prenez rendez-vous avec un médecin ophtalmologiste pour un bilan visuel approfondi.');
      items.add(isEn
          ? 'Present these screening indicators to your practitioner during your consultation.'
          : 'Présentez ces résultats indicatifs de dépistage à votre médecin spécialiste.');
    }

    return items;
  }

  static String _buildReliabilityNote(ReliabilityInput r, bool isEn) {
    final buffer = StringBuffer();
    if (r.cheatWarningsCount > 0) {
      buffer.write(isEn
          ? 'Note: ${r.cheatWarningsCount} head pose or distance warning(s) were recorded during the session. '
          : 'Note : ${r.cheatWarningsCount} avertissement(s) de distance ou de position ont été enregistrés pendant l\'examen. ');
    }
    if (r.ambientLightLux != null) {
      buffer.write(isEn
          ? 'Ambient lighting: ${r.ambientLightLux!.toStringAsFixed(0)} lux. '
          : 'Éclairage ambiant : ${r.ambientLightLux!.toStringAsFixed(0)} lux. ');
    }
    if (r.testDistanceCm != null) {
      buffer.write(isEn
          ? 'Average distance: ${r.testDistanceCm!.toStringAsFixed(0)} cm. '
          : 'Distance moyenne : ${r.testDistanceCm!.toStringAsFixed(0)} cm. ');
    }
    if (buffer.isEmpty) {
      buffer.write(isEn
          ? 'Test executed under normal calibrated environment conditions.'
          : 'Examen réalisé dans des conditions d\'environnement et de distance calibrées.');
    }
    return buffer.toString().trim();
  }

  static List<GlossaryItem> _buildGlossary(ScreeningExplanationInput input, bool isEn) {
    if (isEn) {
      return [
        const GlossaryItem(
          term: 'Visual Acuity',
          definition: 'The ability of the eye to distinguish fine details and shapes at a specified distance.',
        ),
        const GlossaryItem(
          term: 'Peripheral Visual Field',
          definition: 'The total area that can be seen when the eyes are focused on a central fixed point.',
        ),
        const GlossaryItem(
          term: 'Glare Recovery',
          definition: 'The time required for retinal sensitivity to return to normal after exposure to intense bright light.',
        ),
      ];
    }
    return [
      const GlossaryItem(
        term: 'Acuité visuelle',
        definition: 'Capacité de l\'œil à distinguer de fins détails et des formes nettes à une distance donnée.',
      ),
      const GlossaryItem(
        term: 'Champ visuel périphérique',
        definition: 'Espace total perçu par le regard lorsqu\'il reste fixé droit devant sur un point central.',
      ),
      const GlossaryItem(
        term: 'Récupération à l\'éblouissement',
        definition: 'Temps nécessaire à la rétine pour retrouver une vision nette après une exposition à une lumière éblouissante.',
      ),
    ];
  }

  static String _formatTestName(String key, bool isEn) {
    if (key.contains('acuity')) return isEn ? 'Visual Acuity' : 'Acuité visuelle';
    if (key.contains('color')) return isEn ? 'Color Vision' : 'Vision des couleurs';
    if (key.contains('field')) return isEn ? 'Visual Field' : 'Champ visuel';
    if (key.contains('glare')) return isEn ? 'Glare Recovery' : 'Récupération à l\'éblouissement';
    if (key.contains('near')) return isEn ? 'Near Vision' : 'Vision de près';
    return key;
  }
}
