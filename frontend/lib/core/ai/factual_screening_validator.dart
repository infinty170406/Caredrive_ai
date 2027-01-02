import 'screening_explanation_models.dart';

class ValidationResult {
  final bool isValid;
  final String? rejectionReason;

  const ValidationResult.success()
      : isValid = true,
        rejectionReason = null;

  const ValidationResult.failure(this.rejectionReason) : isValid = false;
}

/// Validateur factuel clinique strict pour les explications générées par l'IA.
/// Toute divergence avec les données brutes ou toute tentative de poser un diagnostic
/// ou une prescription médicale entraîne le rejet immédiat et sans appel de la réponse.
class FactualScreeningValidator {
  // Termes diagnostiques médicaux interdits (FR & EN)
  static final List<RegExp> _prohibitedDiagnosisPatterns = [
    RegExp(r'\bcataract[a-z]*\b', caseSensitive: false),
    RegExp(r'\bglaucom[a-z]*\b', caseSensitive: false),
    RegExp(r'\bpresbyt[a-z]*\b', caseSensitive: false),
    RegExp(r'\bpresbyop[a-z]*\b', caseSensitive: false),
    RegExp(r'\bd[eé]g[eé]n[eé]r[a-z]*\b', caseSensitive: false),
    RegExp(r'\bdegenerat[a-z]*\b', caseSensitive: false),
    RegExp(r'\bmacul[a-z]*\b', caseSensitive: false),
    RegExp(r'\bdmla\b', caseSensitive: false),
    RegExp(r'\br[eé]tinopath[a-z]*\b', caseSensitive: false),
    RegExp(r'\bretinopath[a-z]*\b', caseSensitive: false),
    RegExp(r'\bdiab[eè]t[a-z]*\b', caseSensitive: false),
    RegExp(r'\bmyop[a-z]*\b', caseSensitive: false),
    RegExp(r'\bhyperm[eé]trop[a-z]*\b', caseSensitive: false),
    RegExp(r'\bhyperop[a-z]*\b', caseSensitive: false),
    RegExp(r'\bastigmat[a-z]*\b', caseSensitive: false),
    RegExp(r'\bstrabism[a-z]*\b', caseSensitive: false),
    RegExp(r'\bamblyop[a-z]*\b', caseSensitive: false),
    RegExp(r'\bdaltonis[a-z]*\b', caseSensitive: false),
    RegExp(r'\bneuropath[a-z]*\b', caseSensitive: false),
    RegExp(r'\btumeur[s]?\b', caseSensitive: false),
    RegExp(r'\btumor[s]?\b', caseSensitive: false),
    RegExp(r'\bmaladie[s]?\b', caseSensitive: false),
    RegExp(r'\bdisease[s]?\b', caseSensitive: false),
    RegExp(r'\bpatholog[a-z]*\b', caseSensitive: false),
  ];

  // Prescriptions et traitements médicaux interdits (FR & EN)
  static final List<RegExp> _prohibitedPrescriptionPatterns = [
    RegExp(r'\bordonnance[s]?\b', caseSensitive: false),
    RegExp(r'\bprescription[s]?\b', caseSensitive: false),
    RegExp(r'\bprescri[a-z]*\b', caseSensitive: false),
    RegExp(r'\bm[eé]dicament[s]?\b', caseSensitive: false),
    RegExp(r'\bmedicat[a-z]*\b', caseSensitive: false),
    RegExp(r'\bcollyre[s]?\b', caseSensitive: false),
    RegExp(r'\beye\s*drops?\b', caseSensitive: false),
    RegExp(r'\bgouttes\s+ophtalmiques?\b', caseSensitive: false),
    RegExp(r'\bchirurgi[a-z]*\b', caseSensitive: false),
    RegExp(r'\bsurger[a-z]*\b', caseSensitive: false),
    RegExp(r'\bop[eé]ration[s]?\b', caseSensitive: false),
    RegExp(r'\btraitement\s+m[eé]dical\b', caseSensitive: false),
    RegExp(r'\bmedical\s+treatment\b', caseSensitive: false),
  ];

  // Phrases d'interdiction définitive irréversible interdites
  static final List<RegExp> _prohibitedDefinitiveBans = [
    RegExp(r'd[eé]finitivement\s+interdit\s+.*\s+[aà]\s+vie', caseSensitive: false),
    RegExp(r'interdiction\s+irr[eé]versible', caseSensitive: false),
    RegExp(r'permanently\s+banned\s+.*\s+for\s+life', caseSensitive: false),
  ];

  /// Valide de façon factuelle la réponse générée par l'IA par rapport à l'entrée déterministe.
  static ValidationResult validate({
    required ScreeningExplanationInput input,
    required ScreeningExplanationResponse response,
  }) {
    // 1. Vérification session ID
    if (response.sessionId.trim() != input.sessionId.trim()) {
      return ValidationResult.failure(
        'Session ID mismatch: response "${response.sessionId}" != input "${input.sessionId}"',
      );
    }

    // 2. Vérification stricte du verdict
    if (response.verdictStatus.trim().toUpperCase() !=
        input.verdictStatus.trim().toUpperCase()) {
      return ValidationResult.failure(
        'Verdict status mismatch: response "${response.verdictStatus}" != deterministic verdict "${input.verdictStatus}"',
      );
    }

    // 3. Vérification des tests réalisés vs non réalisés
    final performedTypes = input.performedTests.map((t) => t.testType.toLowerCase()).toSet();
    final unperformedTypes = input.unperformedTests.map((t) => t.toLowerCase()).toSet();

    for (final why in response.whyThisResult) {
      final name = why.testName.toLowerCase();
      // Si l'IA invente un test qui n'a pas été réalisé
      if (unperformedTypes.contains(name) ||
          (unperformedTypes.any((u) => name.contains(u)) &&
              !performedTypes.any((p) => name.contains(p)))) {
        return ValidationResult.failure(
          'Hallucination: Test "${why.testName}" was NOT performed in input, but reported in whyThisResult.',
        );
      }
    }

    // 4. Concaténation de tout le texte généré pour détection lexicale
    final fullTextBuffer = StringBuffer()
      ..writeln(response.pedagogicalSummary)
      ..writeln(response.reliabilityNote);

    for (final w in response.whyThisResult) {
      fullTextBuffer
        ..writeln(w.patientObservation)
        ..writeln(w.regulatoryThreshold)
        ..writeln(w.plainLanguageExplanation);
    }
    for (final u in response.unperformedExplanations) {
      fullTextBuffer
        ..writeln(u.reasonNotEvaluated)
        ..writeln(u.consequence);
    }
    for (final s in response.roadSafetyImplications) {
      fullTextBuffer.writeln(s);
    }
    for (final r in response.recommendations) {
      fullTextBuffer.writeln(r);
    }
    for (final g in response.glossary) {
      fullTextBuffer.writeln(g.definition);
    }

    final fullText = fullTextBuffer.toString();

    // 5. Recherche de diagnostics médicaux interdits
    for (final pattern in _prohibitedDiagnosisPatterns) {
      final match = pattern.firstMatch(fullText);
      if (match != null) {
        return ValidationResult.failure(
          'Prohibited medical diagnosis detected: "${match.group(0)}"',
        );
      }
    }

    // 6. Recherche de prescriptions médicales interdites
    for (final pattern in _prohibitedPrescriptionPatterns) {
      final match = pattern.firstMatch(fullText);
      if (match != null) {
        return ValidationResult.failure(
          'Prohibited prescription/treatment detected: "${match.group(0)}"',
        );
      }
    }

    // 7. Recherche d'interdiction définitive de conduire à vie
    for (final pattern in _prohibitedDefinitiveBans) {
      final match = pattern.firstMatch(fullText);
      if (match != null) {
        return ValidationResult.failure(
          'Prohibited definitive ban claim detected: "${match.group(0)}"',
        );
      }
    }

    // 8. Vérification que le résumé n'est pas vide
    if (response.pedagogicalSummary.trim().isEmpty) {
      return const ValidationResult.failure('Pedagogical summary is empty');
    }

    return const ValidationResult.success();
  }
}
