import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:caredrive_ai/l10n/app_localizations.dart';
import '../../domain/entities/clinical_test_models.dart';
import '../../domain/entities/driver_candidate.dart';
import '../../domain/entities/test_entities.dart';
import '../../domain/entities/vision_thresholds.dart';
import '../../domain/services/scoring_engine.dart';

/// Type de rapport PDF à produire
enum ReportType {
  visionScreening,
  visualFatigue,
}

/// Exception levée lorsque les données obligatoires du candidat sont manquantes ou fictives.
class CandidateValidationException implements Exception {
  final List<String> missingFields;
  const CandidateValidationException(this.missingFields);

  @override
  String toString() =>
      'Données du candidat incomplètes. Champs requis manquants : ${missingFields.join(', ')}';
}

/// Générateur du rapport d'examen clinique et du certificat d'aptitude visuelle
/// conforme à l'Arrêté N° 001/MINT/MINSANTE du 15/01/2024.
class VisionReportGenerator {
  const VisionReportGenerator();

  static pw.ThemeData? _cachedTheme;

  /// Charge et met en cache les polices Unicode embarquées (NotoSans + DejaVuSans fallback)
  /// pour un fonctionnement 100% hors-ligne et sans altération de glyphes.
  static Future<pw.ThemeData> loadTheme({pw.ThemeData? customTheme}) async {
    if (customTheme != null) return customTheme;
    if (_cachedTheme != null) return _cachedTheme!;

    try {
      ByteData regularBytes;
      ByteData boldBytes;
      ByteData italicBytes;
      ByteData? dejavuBytes;

      try {
        regularBytes = await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
        boldBytes = await rootBundle.load('assets/fonts/NotoSans-Bold.ttf');
        italicBytes = await rootBundle.load('assets/fonts/NotoSans-Italic.ttf');
        try {
          dejavuBytes = await rootBundle.load('assets/fonts/DejaVuSans.ttf');
        } catch (_) {
          // Facultatif si non présent dans le bundle
        }
      } catch (_) {
        // Fallback système de fichiers local (notamment pour l'exécution des tests unitaires)
        final regularFile = File('assets/fonts/NotoSans-Regular.ttf');
        final boldFile = File('assets/fonts/NotoSans-Bold.ttf');
        final italicFile = File('assets/fonts/NotoSans-Italic.ttf');
        final dejavuFile = File('assets/fonts/DejaVuSans.ttf');

        if (regularFile.existsSync() && boldFile.existsSync() && italicFile.existsSync()) {
          regularBytes = ByteData.sublistView(await regularFile.readAsBytes());
          boldBytes = ByteData.sublistView(await boldFile.readAsBytes());
          italicBytes = ByteData.sublistView(await italicFile.readAsBytes());
          if (dejavuFile.existsSync()) {
            dejavuBytes = ByteData.sublistView(await dejavuFile.readAsBytes());
          }
        } else {
          rethrow;
        }
      }

      final baseFont = pw.Font.ttf(regularBytes);
      final boldFont = pw.Font.ttf(boldBytes);
      final italicFont = pw.Font.ttf(italicBytes);
      final fallbackFonts = <pw.Font>[];
      if (dejavuBytes != null) {
        fallbackFonts.add(pw.Font.ttf(dejavuBytes));
      }

      _cachedTheme = pw.ThemeData.withFont(
        base: baseFont,
        bold: boldFont,
        italic: italicFont,
        boldItalic: boldFont,
        fontFallback: fallbackFonts,
      );
      return _cachedTheme!;
    } catch (e) {
      debugPrint('Avertissement : chargement des polices Unicode : $e');
      return pw.ThemeData();
    }
  }

  /// Valide strictement les données obligatoires du candidat (aucune donnée fictive acceptée).
  static List<String> validateCandidate(DriverCandidate? candidate) {
    if (candidate == null) {
      return ['Identité du candidat non enregistrée'];
    }
    final missing = <String>[];
    if (candidate.lastName.trim().isEmpty ||
        candidate.lastName.trim().toLowerCase() == 'conducteur') {
      missing.add('Nom de famille');
    }
    if (candidate.firstName.trim().isEmpty) {
      missing.add('Prénom');
    }
    if (candidate.nationalId.trim().isEmpty ||
        candidate.nationalId.trim().toLowerCase() == 'non renseigné' ||
        candidate.nationalId.trim().toLowerCase() == 'non renseigne') {
      missing.add('N° CNI ou document d\'identité');
    }
    if (candidate.phoneNumber.trim().isEmpty ||
        candidate.phoneNumber.trim().toLowerCase() == 'non renseigné' ||
        candidate.phoneNumber.trim().toLowerCase() == 'non renseigne') {
      missing.add('Numéro de téléphone');
    }
    if (candidate.region.trim().isEmpty ||
        candidate.region.trim().toLowerCase() == 'non renseignée' ||
        candidate.region.trim().toLowerCase() == 'non renseigne') {
      missing.add('Région de résidence');
    }
    // Détection de fausses valeurs de secours
    if (candidate.birthDate.year == 2000 &&
        candidate.birthDate.month == 1 &&
        candidate.birthDate.day == 1 &&
        candidate.id == 'CD-NEW') {
      missing.add('Date de naissance réelle (donnée fictive détectée)');
    }
    return missing;
  }

  /// Identifie les épreuves cliniques obligatoires non encore réalisées.
  static List<String> getMissingExaminations(TestSession session) {
    final missing = <String>[];
    final hasAcuity = (session.letterTestsOD.isNotEmpty && session.letterTestsOG.isNotEmpty) ||
        (session.lowVisionOD != null || session.lowVisionOG != null);
    if (!hasAcuity) {
      missing.add('Acuité visuelle (OD et OG)');
    }
    final hasField = session.visualFieldOD != null || session.visualFieldOG != null;
    if (!hasField) {
      missing.add('Champ visuel périphérique');
    }
    if (session.colorVisionResults.isEmpty) {
      missing.add('Vision des couleurs (feux tricolores)');
    }
    if (session.glareRecoveryResults.isEmpty && session.glareAnswers.isEmpty) {
      missing.add('Résistance à l\'éblouissement & récupération maculaire');
    }
    return missing;
  }

  /// Vérifie si l'ensemble des examens obligatoires du protocole ont été réalisés.
  static bool isExaminationComplete(TestSession session) =>
      getMissingExaminations(session).isEmpty;

  /// Génère un nom de fichier unique et sécurisé incluant l'identifiant de session sans exposer de données nominatives.
  static String generateSecureFileName(TestSession session, [DateTime? date]) {
    final now = date ?? DateTime.now();
    final timestamp = '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
    final sessionHash = (session.hashCode.abs() % 1000000).toString().padLeft(6, '0');
    return 'caredrive_certificat_session_${sessionHash}_$timestamp.pdf';
  }

  /// Valide l'intégrité des octets générés pour un fichier PDF (%PDF- et taille minimale).
  static bool validatePdfBytes(Uint8List bytes) {
    if (bytes.length < 1000) return false;
    // Magic bytes %PDF- (0x25, 0x50, 0x44, 0x46, 0x2D)
    if (bytes[0] != 0x25 ||
        bytes[1] != 0x50 ||
        bytes[2] != 0x44 ||
        bytes[3] != 0x46 ||
        bytes[4] != 0x2D) {
      return false;
    }
    return true;
  }

  /// Construit le document PDF complet en validant les données et en appliquant les polices Unicode.
  Future<pw.Document> buildDocument({
    required AptitudeVerdict verdict,
    required TestSession session,
    required DriverCandidate candidate,
    required DateTime testedAt,
    required double workingDistanceCm,
    bool allowPartial = true,
    AppLocalizations? localizations,
    pw.ThemeData? customTheme,
  }) async {
    // 1. Validation du candidat
    final missingFields = validateCandidate(candidate);
    if (missingFields.isNotEmpty && !allowPartial) {
      throw CandidateValidationException(missingFields);
    }

    // 2. Chargement du thème avec polices Unicode embarquées (NotoSans)
    final theme = await loadTheme(customTheme: customTheme);
    final isExamComplete = isExaminationComplete(session);
    final missingExams = getMissingExaminations(session);

    // Score affiché dans le PDF : 0 si aucun test n'a été réalisé
    final bool anyTestPerformed = session.letterTestsOD.isNotEmpty ||
        session.letterTestsOG.isNotEmpty ||
        session.lowVisionOD != null ||
        session.lowVisionOG != null ||
        session.nearVisionOD != null ||
        session.nearVisionOG != null ||
        session.visualFieldOD != null ||
        session.visualFieldOG != null ||
        session.colorVisionResults.isNotEmpty ||
        session.glareRecoveryResults.isNotEmpty ||
        session.glareAnswers.isNotEmpty;
    final int displayScore = anyTestPerformed ? session.overallScore.round() : 0;

    final title = isExamComplete
        ? (localizations?.pdfCertificatAptitudeVisuelleTitle ?? 'CERTIFICAT D\'APTITUDE VISUELLE')
        : 'RAPPORT DE DÉPISTAGE (EXAMEN INCOMPLET)';

    final doc = pw.Document(
      theme: theme,
      title: title,
      author: 'CareDrive-AI',
      subject: 'Certificat médical réglementaire d\'aptitude visuelle',
    );

    final dateStr = _frDate(testedAt);
    final timeStr =
        '${testedAt.hour.toString().padLeft(2, '0')}:${testedAt.minute.toString().padLeft(2, '0')}';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        header: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Text(
              localizations?.pdfRepubliqueCameroun ?? 'RÉPUBLIQUE DU CAMEROUN',
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                letterSpacing: 1.0,
              ),
            ),
            pw.Text(
              localizations?.pdfDeviseCameroun ?? 'Paix - Travail - Patrie',
              style: pw.TextStyle(
                fontSize: 7,
                fontStyle: pw.FontStyle.italic,
              ),
            ),
            pw.SizedBox(height: 3),
            pw.Divider(thickness: 0.6, color: PdfColors.blueGrey300),
            pw.SizedBox(height: 2),
          ],
        ),
        footer: (context) => pw.Column(
          children: [
            pw.Divider(thickness: 0.5, color: PdfColors.blueGrey200),
            pw.SizedBox(height: 2),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Expanded(
                  child: pw.Text(
                    'Rapport de dépistage - document non signé ne remplaçant pas un certificat délivré par un professionnel habilité.',
                    style: const pw.TextStyle(fontSize: 5.5, color: PdfColors.grey700),
                  ),
                ),
                pw.Text(
                  'Page ${context.pageNumber} / ${context.pagesCount}',
                  style: pw.TextStyle(fontSize: 6, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800),
                ),
              ],
            ),
          ],
        ),
        build: (context) => [
          pw.SizedBox(height: 2),
          // Titre principal du rapport
          pw.Center(
            child: pw.Text(
              title,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: isExamComplete ? PdfColors.blueGrey900 : PdfColors.amber900,
              ),
            ),
          ),
          pw.SizedBox(height: 1),
          pw.Center(
            child: pw.Text(
              localizations?.pdfRefArrete ?? 'Réf. Arrêté N° 001/MINT/MINSANTE du 15/01/2024',
              textAlign: pw.TextAlign.center,
              style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700),
            ),
          ),
          if (!isExamComplete) ...[
            pw.SizedBox(height: 4),
            pw.Container(
              padding: const pw.EdgeInsets.all(6),
              decoration: pw.BoxDecoration(
                color: PdfColors.amber50,
                border: pw.Border.all(color: PdfColors.amber800, width: 0.8),
                borderRadius: pw.BorderRadius.circular(3),
              ),
              child: pw.Row(
                children: [
                  pw.Text('[!] ', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.amber900, fontSize: 7.5)),
                  pw.Expanded(
                    child: pw.Text(
                      'ATTENTION : Cet examen est incomplet (${missingExams.length} épreuve(s) manquante(s)). Aucun certificat définitif d\'aptitude ne peut être émis.',
                      style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold, color: PdfColors.amber900),
                    ),
                  ),
                ],
              ),
            ),
          ],
          pw.SizedBox(height: 3),

          // ── 1. IDENTITÉ DU CANDIDAT ─────────────────────────────────────
          _buildSectionHeader('1. IDENTITÉ DU CANDIDAT'),
          pw.SizedBox(height: 2),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey50,
              border: pw.Border.all(color: PdfColors.grey300),
              borderRadius: pw.BorderRadius.circular(3),
            ),
            child: pw.Column(
              children: [
                _buildDataPair(
                  'N° Pièce d\'identité (CNI) :', candidate.nationalId,
                  'Classe de permis visée :', '${candidate.licenseClassTargeted.code} — ${candidate.licenseClassTargeted.label}',
                ),
                _buildDataPair(
                  'Nom :', candidate.lastName.toUpperCase(),
                  'Prénom(s) :', candidate.firstName,
                ),
                _buildDataPair(
                  'Date de naissance :', _frDate(candidate.birthDate),
                  'Sexe :', candidate.gender,
                ),
                _buildDataPair(
                  'Téléphone :', candidate.phoneNumber,
                  'Région :', candidate.region,
                ),
                _buildDataPair(
                  'N° de permis existant :', candidate.drivingLicenseNumber.isEmpty ? 'Aucun (premier permis)' : candidate.drivingLicenseNumber,
                  'Correction optique portée :', candidate.hasSpectaclesCorrection ? 'Oui (lunettes / lentilles)' : 'Non',
                ),
                _buildDataPair(
                  'Monophtalmie (œil unique) :', candidate.isMonophtalmie ? 'Oui' : 'Non',
                  'Distance de test compensée :', '${workingDistanceCm.toStringAsFixed(0)} cm',
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 3),

          // ── 2. RÉSULTATS DES ÉPREUVES CLINIQUES ────────────────────────
          _buildSectionHeader('2. MESURES ET RÉSULTATS DES ÉPREUVES CLINIQUES'),
          pw.SizedBox(height: 2),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey50,
              border: pw.Border.all(color: PdfColors.grey300),
              borderRadius: pw.BorderRadius.circular(3),
            ),
            child: pw.Column(
              children: [
                // En-têtes de colonnes
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(vertical: 2, horizontal: 3),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.blueGrey900,
                    borderRadius: pw.BorderRadius.circular(2),
                  ),
                  child: pw.Row(
                    children: [
                      pw.Expanded(
                        flex: 4,
                        child: pw.Text(
                          'INFORMATIONS EXAMEN',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: PdfColors.white, letterSpacing: 0.3),
                        ),
                      ),
                      pw.Expanded(
                        flex: 4,
                        child: pw.Text(
                          'RÉSULTATS OBTENUS',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: PdfColors.white, letterSpacing: 0.3),
                        ),
                      ),
                      pw.Expanded(
                        flex: 2,
                        child: pw.Text(
                          'RÉSULTAT CLINIQUE',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: PdfColors.white, letterSpacing: 0.3),
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 3),
                _buildResultRow(
                  label: 'Acuité visuelle Œil Droit (OD)\n[Optotypes Tumbling E]',
                  measured: session.letterTestsOD.isNotEmpty
                      ? '${session.scoreOD.toStringAsFixed(1)}/10 (${session.measuredAcuityOD.toStringAsFixed(2)} décimal)\nReconnaissance : ${session.letterTestsOD.where((t) => t.isCorrect).length}/${session.letterTestsOD.length} optotypes\nFiabilité : ${session.cheatWarningsTriggered == 0 ? "Excellente (stabilité confirmée)" : "Surveillée (${session.cheatWarningsTriggered} alerte(s))"}'
                      : (session.lowVisionOD != null ? 'Protocole Basse Vision (échec optotypes)' : 'Non réalisée'),
                  norme: candidate.isMonophtalmie
                      ? (candidate.licenseClassTargeted.isHeavy ? '≥ 8/10' : '> 6/10')
                      : (candidate.licenseClassTargeted.isHeavy ? '≥ 8/10' : '≥ 5/10'),
                  status: session.letterTestsOD.isNotEmpty
                      ? (session.scoreOD >= (candidate.licenseClassTargeted.isHeavy ? 8.0 : (candidate.isMonophtalmie ? 6.0 : 5.0)) ? 'Conforme' : 'Déficit')
                      : 'En attente',
                ),
                _buildResultRow(
                  label: 'Acuité visuelle Œil Gauche (OG)\n[Optotypes Tumbling E]',
                  measured: candidate.isMonophtalmie
                      ? 'Sans objet (monophtalmie déclarée)'
                      : (session.letterTestsOG.isNotEmpty
                          ? '${session.scoreOG.toStringAsFixed(1)}/10 (${session.measuredAcuityOG.toStringAsFixed(2)} décimal)\nReconnaissance : ${session.letterTestsOG.where((t) => t.isCorrect).length}/${session.letterTestsOG.length} optotypes\nFiabilité : ${session.cheatWarningsTriggered == 0 ? "Excellente (stabilité confirmée)" : "Surveillée (${session.cheatWarningsTriggered} alerte(s))"}'
                          : (session.lowVisionOG != null ? 'Protocole Basse Vision (échec optotypes)' : 'Non réalisée')),
                  norme: candidate.isMonophtalmie
                      ? 'Sans objet (œil unique)'
                      : (candidate.licenseClassTargeted.isHeavy ? '≥ 5/10' : '≥ 1/10'),
                  status: candidate.isMonophtalmie
                      ? 'Conforme'
                      : (session.letterTestsOG.isNotEmpty
                          ? (session.scoreOG >= (candidate.licenseClassTargeted.isHeavy ? 5.0 : 1.0) ? 'Conforme' : 'Déficit')
                          : 'En attente'),
                ),
                _buildResultRow(
                  label: 'Vision de près (Optotypes P2)',
                  measured: session.nearVisionOD != null && session.nearVisionOG != null
                      ? (session.nearVisionOD!.allPassed && session.nearVisionOG!.allPassed ? 'Réussie (P2 lu)' : 'Échec P2')
                      : 'Non évaluée',
                  norme: 'Texte Parinaud 2 lu à 40 cm',
                  status: session.nearVisionOD != null ? ((session.nearVisionOD!.allPassed && (session.nearVisionOG?.allPassed ?? true)) ? 'Conforme' : 'Déficit') : 'Non requise',
                ),
                _buildResultRow(
                  label: 'Champ visuel — Œil Droit (OD)\n[Dépistage cinétique MRF]',
                  measured: session.visualFieldOD != null
                      ? 'Étendue : ${session.visualFieldOD!.horizontalExtentDeg}° horiz. / ±${session.visualFieldOD!.verticalUpDeg}° vert.\nZones : 4 quadrants (centre & périphérie)\nDétections : ${session.visualFieldOD!.stimuliSeen} vus • Non-détections : ${session.visualFieldOD!.stimuliMissed} (${session.visualFieldOD!.stimuliPresented} testés)\nTR moyen : ${session.visualFieldOD!.meanReactionTimeMs.toStringAsFixed(0)} ms\nFiabilité : ${session.visualFieldOD!.reliabilityStatus.label} (Fix: ${session.visualFieldOD!.fixationLosses}, FP: ${session.visualFieldOD!.falsePositives}, FN: ${session.visualFieldOD!.falseNegatives})'
                      : 'Non réalisé',
                  norme: candidate.licenseClassTargeted.isHeavy ? '≥ 150° horizontal / ±20° vertical' : '≥ 120° horizontal / ±15° vertical',
                  status: session.visualFieldOD != null
                      ? (session.visualFieldOD!.reliabilityStatus == VisualFieldReliabilityStatus.unreliableToRetest
                          ? 'À refaire'
                          : (session.visualFieldOD!.isCompliant(candidate.licenseClassTargeted) ? 'Conforme' : 'Déficit'))
                      : 'En attente',
                ),
                _buildResultRow(
                  label: 'Champ visuel — Œil Gauche (OG)\n[Dépistage cinétique MRF]',
                  measured: candidate.isMonophtalmie
                      ? 'Sans objet (monophtalmie déclarée)'
                      : (session.visualFieldOG != null
                          ? 'Étendue : ${session.visualFieldOG!.horizontalExtentDeg}° horiz. / ±${session.visualFieldOG!.verticalUpDeg}° vert.\nZones : 4 quadrants (centre & périphérie)\nDétections : ${session.visualFieldOG!.stimuliSeen} vus • Non-détections : ${session.visualFieldOG!.stimuliMissed} (${session.visualFieldOG!.stimuliPresented} testés)\nTR moyen : ${session.visualFieldOG!.meanReactionTimeMs.toStringAsFixed(0)} ms\nFiabilité : ${session.visualFieldOG!.reliabilityStatus.label} (Fix: ${session.visualFieldOG!.fixationLosses}, FP: ${session.visualFieldOG!.falsePositives}, FN: ${session.visualFieldOG!.falseNegatives})'
                          : 'Non réalisé'),
                  norme: candidate.isMonophtalmie ? 'Sans objet (œil unique)' : (candidate.licenseClassTargeted.isHeavy ? '≥ 150° horizontal / ±20° vertical' : '≥ 120° horizontal / ±15° vertical'),
                  status: candidate.isMonophtalmie
                      ? 'Conforme'
                      : (session.visualFieldOG != null
                          ? (session.visualFieldOG!.reliabilityStatus == VisualFieldReliabilityStatus.unreliableToRetest
                              ? 'À refaire'
                              : (session.visualFieldOG!.isCompliant(candidate.licenseClassTargeted) ? 'Conforme' : 'Déficit'))
                          : 'En attente'),
                ),
                _buildResultRow(
                  label: 'Vision des couleurs (Feux tricolores)',
                  measured: session.colorVisionResults.isNotEmpty
                      ? '${session.colorVisionCorrectCount} / ${session.colorVisionResults.length} cibles reconnues'
                      : 'Non réalisée',
                  norme: 'Reconnaissance impérative Rouge / Vert / Ambre',
                  status: session.colorVisionResults.isNotEmpty ? (session.colorVisionCorrectCount == session.colorVisionResults.length ? 'Conforme' : 'Déficit') : 'En attente',
                ),
                _buildResultRow(
                  label: 'Éblouissement — Récupération (TR)',
                  measured: session.meanRecoveryTimeSeconds != null
                      ? '${session.meanRecoveryTimeSeconds!.toStringAsFixed(1)} s (moyenne sur ${session.glareRecoveryResults.length} essai(s))'
                      : 'Non réalisé',
                  norme: 'TR ≤ ${VisionThresholds.maxRecoveryTimeSeconds.toStringAsFixed(0)} secondes',
                  status: session.meanRecoveryTimeSeconds != null
                      ? (session.meanRecoveryTimeSeconds! <= VisionThresholds.maxRecoveryTimeSeconds ? 'Conforme' : 'Délai excessif')
                      : 'En attente',
                ),
                pw.Divider(color: PdfColors.grey300),
                // Score global sur 100
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 4),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Score Global de l\'Examen (synthèse clinique) :',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9.5),
                      ),
                      pw.Text(
                        '$displayScore / 100',
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 11,
                          color: displayScore >= 70 ? PdfColors.green800 : PdfColors.red800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 8),

          // ── 3. DÉCISION ET APTITUDE RÉGLEMENTAIRE ────────────────────────
          _buildSectionHeader('3. DÉCISION ET APTITUDE RÉGLEMENTAIRE'),
          pw.SizedBox(height: 4),
          _buildDecisionContainer(
            verdict: verdict,
            isExamComplete: isExamComplete,
            missingExams: missingExams,
            localizations: localizations,
          ),
          pw.SizedBox(height: 4),

          // ── 4. VALIDATION ET SIGNATURES ────────────────────────
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _buildSectionHeader('4. VALIDATION ET SIGNATURES'),
              pw.SizedBox(height: 3),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Signature candidat
                  pw.Expanded(
                    flex: 2,
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(4),
                      height: 70,
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey400),
                        borderRadius: pw.BorderRadius.circular(3),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            'Signature du Candidat :',
                            style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
                          ),
                          pw.Text(
                            'Je certifie l\'exactitude des renseignements déclarés.',
                            style: const pw.TextStyle(fontSize: 5.5, color: PdfColors.grey600),
                          ),
                          pw.Text(
                            'Date : $dateStr',
                            style: const pw.TextStyle(fontSize: 6),
                          ),
                        ],
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 8),
                  // Cachet et signature autorité
                  pw.Expanded(
                    flex: 2,
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(4),
                      height: 70,
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey400),
                        borderRadius: pw.BorderRadius.circular(3),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            'Autorité Habilitée / Praticien :',
                            style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
                          ),
                          pw.Center(
                            child: pw.Text(
                              '[ Cadre réservé au cachet officiel ]',
                              style: const pw.TextStyle(fontSize: 6.8, color: PdfColors.grey500),
                            ),
                          ),
                          pw.Text(
                            'Fait le : $dateStr à $timeStr',
                            style: const pw.TextStyle(fontSize: 7),
                          ),
                        ],
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 8),
                  // QR Code de vérification
                  pw.Container(
                    width: 70,
                    height: 70,
                    padding: const pw.EdgeInsets.all(4),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.grey400),
                      borderRadius: pw.BorderRadius.circular(3),
                      color: PdfColors.white,
                    ),
                    child: pw.Column(
                      mainAxisAlignment: pw.MainAxisAlignment.center,
                      children: [
                        pw.BarcodeWidget(
                          barcode: pw.Barcode.qrCode(),
                          data: 'https://www.facebook.com/share/1Bw5j5WQcp/',
                          width: 56,
                          height: 56,
                          color: PdfColors.black,
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'Vérifier / Contacter',
                          style: const pw.TextStyle(fontSize: 5, color: PdfColors.grey700),
                          textAlign: pw.TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    return doc;
  }

  /// Génère les octets uniques du document PDF et valide leur intégrité.
  Future<Uint8List> generatePdfBytes({
    required AptitudeVerdict verdict,
    required TestSession session,
    required DriverCandidate candidate,
    required DateTime testedAt,
    required double workingDistanceCm,
    AppLocalizations? localizations,
    pw.ThemeData? customTheme,
  }) async {
    final doc = await buildDocument(
      verdict: verdict,
      session: session,
      candidate: candidate,
      testedAt: testedAt,
      workingDistanceCm: workingDistanceCm,
      localizations: localizations,
      customTheme: customTheme,
    );

    final bytes = await doc.save();
    if (!validatePdfBytes(bytes)) {
      throw Exception('Erreur critique : les octets PDF générés sont invalides ou corrompus.');
    }
    return bytes;
  }

  /// Écrit réellement le fichier PDF sur le stockage de l'appareil (sans double génération).
  /// Si [preferDownloadsDir] est vrai, privilégie le dossier Téléchargements (Downloads)
  /// sur Desktop (Windows / Linux / macOS) avec repli sur Documents.
  Future<File> saveToFile(
    Uint8List bytes, {
    String? customFileName,
    TestSession? session,
    bool preferDownloadsDir = false,
  }) async {
    final fileName = customFileName ??
        (session != null
            ? generateSecureFileName(session)
            : 'caredrive_certificat_${DateTime.now().millisecondsSinceEpoch}.pdf');

    Directory? targetDir;
    if (preferDownloadsDir) {
      try {
        targetDir = await getDownloadsDirectory();
      } catch (_) {
        targetDir = null;
      }
    }
    targetDir ??= await getApplicationDocumentsDirectory();

    if (!targetDir.existsSync()) {
      await targetDir.create(recursive: true);
    }

    final sep = Platform.pathSeparator;
    final file = File('${targetDir.path}$sep$fileName');
    await file.writeAsBytes(bytes, flush: true);

    // Vérification de la réouverture après écriture
    final verifiedBytes = await file.readAsBytes();
    if (!validatePdfBytes(verifiedBytes)) {
      throw Exception('Échec de validation après écriture : le fichier est illisible ou corrompu.');
    }
    return file;
  }

  // ──────────────────────────────────────────────────────────────────────────
  // HELPERS DE MISE EN PAGE PDF FLUIDE
  // ──────────────────────────────────────────────────────────────────────────

  pw.Widget _buildSectionHeader(String title) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(vertical: 1, horizontal: 3),
      decoration: const pw.BoxDecoration(
        border: pw.Border(left: pw.BorderSide(color: PdfColors.blueGrey800, width: 2)),
      ),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 8,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.blueGrey900,
        ),
      ),
    );
  }

  pw.Widget _buildDataPair(String label1, String val1, String label2, String val2) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 0.5),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Row(
              children: [
                pw.Text(label1, style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
                pw.SizedBox(width: 3),
                pw.Expanded(
                  child: pw.Text(val1, style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
                ),
              ],
            ),
          ),
          pw.SizedBox(width: 8),
          pw.Expanded(
            child: pw.Row(
              children: [
                pw.Text(label2, style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
                pw.SizedBox(width: 3),
                pw.Expanded(
                  child: pw.Text(val2, style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildResultRow({
    required String label,
    required String measured,
    required String norme,
    required String status,
  }) {
    final clinicalResult = status;

    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Container(
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey200, width: 0.3)),
        ),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Colonne 1: Informations concernant l'examen (40%)
            pw.Expanded(
              flex: 4,
              child: pw.Padding(
                padding: const pw.EdgeInsets.only(right: 6, top: 1, bottom: 1),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      label,
                      style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold, color: PdfColors.blueGrey900, height: 1.2),
                    ),
                    pw.SizedBox(height: 1),
                    pw.Text(
                      'Norme : $norme',
                      style: const pw.TextStyle(fontSize: 6, color: PdfColors.grey600, height: 1.1),
                    ),
                  ],
                ),
              ),
            ),
            // Colonne 2: Résultats obtenus (40%)
            pw.Expanded(
              flex: 4,
              child: pw.Padding(
                padding: const pw.EdgeInsets.only(right: 6, top: 1, bottom: 1),
                child: pw.Text(
                  measured,
                  style: const pw.TextStyle(fontSize: 6.8, height: 1.2),
                ),
              ),
            ),
            // Colonne 3: Résultats cliniques sur lesquels on s'appuie (20%)
            pw.Expanded(
              flex: 2,
              child: pw.Padding(
                padding: const pw.EdgeInsets.only(top: 1, bottom: 1),
                child: pw.Text(
                  clinicalResult,
                  textAlign: pw.TextAlign.right,
                  style: pw.TextStyle(
                    fontSize: 7,
                    fontWeight: pw.FontWeight.bold,
                    height: 1.2,
                    color: clinicalResult == 'Conforme'
                        ? PdfColors.green800
                        : (clinicalResult == 'Déficit' ||
                                clinicalResult == 'Délai excessif' ||
                                clinicalResult == 'Échec P2' ||
                                clinicalResult == 'À refaire'
                            ? PdfColors.red800
                            : (clinicalResult == 'Prudence'
                                ? PdfColors.amber800
                                : PdfColors.grey700)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _buildDecisionContainer({
    required AptitudeVerdict verdict,
    required bool isExamComplete,
    required List<String> missingExams,
    AppLocalizations? localizations,
  }) {
    if (!isExamComplete) {
      return pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey400, width: 1),
          borderRadius: pw.BorderRadius.circular(4),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Statut principal - GRAND
            pw.Center(
              child: pw.Text(
                'EXAMEN INCOMPLET',
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 22,
                  color: PdfColors.amber800,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Center(
              child: pw.Text(
                'STATUT',
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey600,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Divider(color: PdfColors.grey300, thickness: 0.5),
            pw.SizedBox(height: 6),
            pw.Text(
              'Le dépistage n\'est pas finalisé. Les épreuves suivantes doivent impérativement être passées pour statuer sur l\'aptitude visuelle :',
              style: const pw.TextStyle(fontSize: 8.5),
            ),
            pw.SizedBox(height: 4),
            for (final m in missingExams)
              pw.Padding(
                padding: const pw.EdgeInsets.only(left: 8, bottom: 2),
                child: pw.Text('• $m', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColors.amber900)),
              ),
          ],
        ),
      );
    }

    final color = _verdictColor(verdict.status);
    final label = verdict.statusLabel(localizations);

    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400, width: 0.8),
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // Verdict principal - GRAND et COLORE
          pw.Center(
            child: pw.Text(
              label,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 20,
                color: color,
                letterSpacing: 1.0,
              ),
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Center(
            child: pw.Text(
              'VERDICT CLINIQUE DÉFINITIF',
              style: const pw.TextStyle(
                fontSize: 7,
                color: PdfColors.grey600,
                letterSpacing: 0.5,
              ),
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Divider(color: PdfColors.grey300, thickness: 0.4),
          pw.SizedBox(height: 3),
          // Liste motivée des items du verdict
          for (final item in verdict.items)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 1),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    item.isFailure ? '[X] ' : '[OK] ',
                    style: pw.TextStyle(
                      color: item.isFailure ? PdfColors.red800 : PdfColors.green800,
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 7,
                    ),
                  ),
                  pw.Expanded(
                    child: pw.Text(
                      '${item.label} : ${item.detail}',
                      style: pw.TextStyle(
                        fontSize: 7,
                        color: item.isFailure ? PdfColors.red900 : PdfColors.black,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (verdict.needsCorrection) ...[
            pw.SizedBox(height: 3),
            pw.Container(
              padding: const pw.EdgeInsets.all(3),
              decoration: pw.BoxDecoration(
                color: PdfColors.amber100,
                borderRadius: pw.BorderRadius.circular(2),
              ),
              child: pw.Text(
                verdict.correctionMention(localizations),
                style: pw.TextStyle(
                  fontSize: 7,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.amber900,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  PdfColor _verdictColor(AptitudeStatus status) {
    switch (status) {
      case AptitudeStatus.apte:
        return PdfColors.green800;
      case AptitudeStatus.conditionnel:
        return PdfColors.amber800;
      case AptitudeStatus.inapte:
        return PdfColors.red800;
    }
  }

  static String _frDate(DateTime d) {
    const months = [
      'janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet',
      'août', 'septembre', 'octobre', 'novembre', 'décembre',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  /// Génère un nom de fichier sécurisé pour le certificat de fatigue visuelle.
  static String generateSecureFatigueFileName(VisualFatigueResult result, [DateTime? date]) {
    final now = date ?? DateTime.now();
    final timestamp = '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
    final hash = (result.hashCode.abs() % 1000000).toString().padLeft(6, '0');
    return 'caredrive_fatigue_vfi_${hash}_$timestamp.pdf';
  }

  /// Construit le document PDF officiel d'évaluation de la fatigue visuelle (VFI).
  Future<pw.Document> buildFatigueDocument({
    required VisualFatigueResult result,
    DriverCandidate? candidate,
    String? aiAnalysis,
    DateTime? testedAt,
    AppLocalizations? localizations,
    pw.ThemeData? customTheme,
  }) async {
    final theme = await loadTheme(customTheme: customTheme);
    final examDate = testedAt ?? result.testedAt;
    final dateStr = _frDate(examDate);
    final timeStr =
        '${examDate.hour.toString().padLeft(2, '0')}:${examDate.minute.toString().padLeft(2, '0')}';

    final score = result.fatigueIndex;
    final level = result.fatigueLevelLabel;
    final scoreColor = score < 35
        ? PdfColors.green800
        : (score < 65 ? PdfColors.amber800 : PdfColors.red800);

    final doc = pw.Document(
      theme: theme,
      title: 'ATTESTATION D\'ÉVALUATION DE LA FATIGUE VISUELLE (VFI)',
      author: 'CareDrive-AI',
      subject: 'Bilan d\'évaluation oculo-cognitive et de vigilance au volant',
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 28, vertical: 20),
        header: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Text(
              localizations?.pdfRepubliqueCameroun ?? 'RÉPUBLIQUE DU CAMEROUN',
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                letterSpacing: 1.1,
              ),
            ),
            pw.Text(
              localizations?.pdfDeviseCameroun ?? 'Paix - Travail - Patrie',
              style: pw.TextStyle(fontSize: 9, fontStyle: pw.FontStyle.italic),
            ),
            pw.SizedBox(height: 6),
            pw.Divider(thickness: 0.8, color: PdfColors.blueGrey300),
            pw.SizedBox(height: 4),
          ],
        ),
        footer: (context) => pw.Column(
          children: [
            pw.Divider(thickness: 0.8, color: PdfColors.blueGrey200),
            pw.SizedBox(height: 4),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Expanded(
                  child: pw.Text(
                    'Attestation de fatigue visuelle VFI — Dispositif numérique d\'aide à la vigilance routière CareDrive-AI.',
                    style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700),
                  ),
                ),
                pw.Text(
                  'Page ${context.pageNumber} / ${context.pagesCount}',
                  style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800),
                ),
              ],
            ),
          ],
        ),
        build: (context) => [
          pw.SizedBox(height: 4),
          pw.Center(
            child: pw.Text(
              'ATTESTATION D\'ÉVALUATION DE LA FATIGUE VISUELLE (VFI)',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                fontSize: 14.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blueGrey900,
              ),
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Center(
            child: pw.Text(
              'Protocole d\'Évaluation Oculo-Cognitive & Prévention de la Somnolence au Volant',
              textAlign: pw.TextAlign.center,
              style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
            ),
          ),
          pw.SizedBox(height: 8),

          // ── 1. IDENTITÉ DU PATIENT / CANDIDAT ────────────────────────────
          _buildSectionHeader('1. INFORMATIONS DU CANDIDAT / PATIENT'),
          pw.SizedBox(height: 4),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey50,
              border: pw.Border.all(color: PdfColors.grey300),
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Column(
              children: [
                _buildDataPair(
                  'Nom et Prénom :', candidate?.fullName.isNotEmpty == true ? candidate!.fullName : 'Candidat en cours d\'évaluation',
                  'Classe de permis :', candidate != null ? '${candidate.licenseClassTargeted.code} — ${candidate.licenseClassTargeted.label}' : 'B (Léger)',
                ),
                _buildDataPair(
                  'N° Pièce d\'identité :', candidate?.nationalId.isNotEmpty == true ? candidate!.nationalId : 'Non renseigné',
                  'Date de l\'évaluation :', '$dateStr à $timeStr',
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 8),

          // ── 2. RÉSULTATS DES SOUS-TESTS DE FATIGUE VISUELLE ───────────────
          _buildSectionHeader('2. MESURES PHYSIOLOGIQUES & ÉPREUVES DE FATIGUE'),
          pw.SizedBox(height: 4),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey50,
              border: pw.Border.all(color: PdfColors.grey300),
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Column(
              children: [
                _buildResultRow(
                  label: '1. Seuil de Fusion Lumineuse (CFF)',
                  measured: '${result.cff.thresholdHz.toStringAsFixed(1)} Hz (Baisse oculaire : ${result.cff.fatigueDropPercentage.toStringAsFixed(1)}%)',
                  norme: 'Réf. individuelle : ${result.cff.baselineHz.toStringAsFixed(1)} Hz',
                  status: result.cff.isNormal ? 'Conforme' : 'Baisse notée',
                ),
                _buildResultRow(
                  label: '2. Sensibilité au Contraste (Landolt)',
                  measured: 'Seuil min : ${result.contrast.minContrastPercentage.toInt()}% | Temps réaction : ${result.contrast.meanReactionTimeMs.round()} ms',
                  norme: 'Min ≤ 25% | TR ≤ 600 ms',
                  status: result.contrast.minContrastPercentage <= 25 ? 'Conforme' : 'Altération',
                ),
                _buildResultRow(
                  label: '3. Débit Vocal & Transcription (Whisper STT)',
                  measured: '${result.reading.wpm.round()} WPM | Détection anomalies : ${result.reading.anomalyAccuracy.round()}%',
                  norme: 'Vitesse ≥ 100 WPM | Précision ≥ 75%',
                  status: result.reading.wpm >= 100 && result.reading.anomalyAccuracy >= 75 ? 'Conforme' : 'Ralenti',
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 8),

          // ── 3. SCORE GLOBAL ET NIVEAU DE VIGILANCE (VFI) ──────────────────
          _buildSectionHeader('3. INDICE GLOBAL DE FATIGUE VISUELLE (VFI)'),
          pw.SizedBox(height: 4),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: pw.BoxDecoration(
              color: PdfColor(scoreColor.red, scoreColor.green, scoreColor.blue, 0.08),
              border: pw.Border.all(color: scoreColor, width: 1.5),
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Score VFI : ${score.toStringAsFixed(0)} %',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: scoreColor,
                      ),
                    ),
                    pw.Text(
                      'Niveau de vigilance : $level',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blueGrey800,
                      ),
                    ),
                  ],
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: pw.BoxDecoration(
                    color: scoreColor,
                    borderRadius: pw.BorderRadius.circular(12),
                  ),
                  child: pw.Text(
                    score < 35 ? 'ENDURANCE SATISFAISANTE' : (score < 65 ? 'ATTENTION REQUISE' : 'PAUSE IMPÉRATIVE'),
                    style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 8),

          // ── 4. ANALYSE CLINIQUE & RECOMMANDATIONS ─────────────────────────
          _buildSectionHeader('4. SYNTHÈSE CLINIQUE & RECOMMANDATIONS DE SÉCURITÉ'),
          pw.SizedBox(height: 4),
          pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(4),
              border: pw.Border.all(color: PdfColors.grey300),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  aiAnalysis != null && aiAnalysis.isNotEmpty
                      ? aiAnalysis
                      : 'Synthèse : Score VFI de ${score.toStringAsFixed(0)}%. ${score < 35 ? "Excellente endurance visuelle et fluidité vocale. Aucun signe d'asténopie." : (score < 65 ? "Fatigue visuelle modérée. Une baisse du débit de parole et de contraste est constatée." : "Fatigue visuelle marquée et baisse de vigilance installées. Risque élevé lors de la conduite.")}\n\nRecommandations : ${score < 35 ? "Poursuivez vos activités en observant les pauses réglementaires toutes les 2 heures." : (score < 65 ? "Accordez-vous une pause de 15 minutes loin des écrans et hydratez-vous." : "PAUSE IMMÉDIATE : Arrêtez la conduite dans une zone sécurisée.")}',
                  style: const pw.TextStyle(fontSize: 8.5, height: 1.35, color: PdfColors.grey900),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  'Avertissement : Ce bilan est délivré à titre indicatif pour la sécurité routière. Il ne remplace pas un diagnostic médical ophtalmologique.',
                  style: pw.TextStyle(fontSize: 7.2, fontStyle: pw.FontStyle.italic, color: PdfColors.grey700),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 8),

          // ── 5. VALIDATION ET SIGNATURES ──────────────────────────────────
          _buildSectionHeader('5. VALIDATION DU BILAN'),
          pw.SizedBox(height: 4),
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(6),
                  height: 65,
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey400),
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Signature du Conducteur / Patient :', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
                      pw.Text('Date : $dateStr', style: const pw.TextStyle(fontSize: 7)),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(width: 14),
              pw.Expanded(
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(6),
                  height: 65,
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey400),
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Cachet / Signature Centre Examinateur :', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
                      pw.Text('Édité le $dateStr à $timeStr', style: const pw.TextStyle(fontSize: 7)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return doc;
  }

  /// Génère les octets uniques du document PDF de fatigue visuelle et valide leur intégrité.
  Future<Uint8List> generateFatiguePdfBytes({
    required VisualFatigueResult result,
    DriverCandidate? candidate,
    String? aiAnalysis,
    DateTime? testedAt,
    AppLocalizations? localizations,
    pw.ThemeData? customTheme,
  }) async {
    final doc = await buildFatigueDocument(
      result: result,
      candidate: candidate,
      aiAnalysis: aiAnalysis,
      testedAt: testedAt,
      localizations: localizations,
      customTheme: customTheme,
    );

    final bytes = await doc.save();
    if (!validatePdfBytes(bytes)) {
      throw Exception('Erreur critique : les octets PDF de fatigue visuelle générés sont invalides ou corrompus.');
    }
    return bytes;
  }
}
