import 'dart:io';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';

import 'package:caredrive_ai/l10n/app_localizations.dart';
import '../../domain/entities/driver_candidate.dart';
import '../../domain/entities/test_entities.dart';
import '../../domain/entities/vision_thresholds.dart';
import '../../domain/services/scoring_engine.dart';

/// Génère le rapport d'examen au format de l'Arrêté
/// N° 001/MINT/MINSANTE du 15/01/2024 (certificat d'aptitude visuelle).
class VisionReportGenerator {
  const VisionReportGenerator();

  Future<pw.Document> buildDocument({
    required AptitudeVerdict verdict,
    required TestSession session,
    required DriverCandidate candidate,
    required DateTime testedAt,
    required double workingDistanceCm,
    AppLocalizations? localizations,
  }) async {
    final doc = pw.Document(title: localizations?.pdfCertificatAptitudeVisuelleTitle ?? 'Certificat d\'aptitude visuelle');
    final now = DateTime.now();

    final name = _candidateLine(candidate);

    final hasFinishedTest = session.isFinished ||
        session.letterTestsOD.isNotEmpty ||
        session.letterTestsOG.isNotEmpty ||
        verdict.items.isNotEmpty;

    final defaultPending = localizations?.enAttenteDunDepistage ?? 'EN ATTENTE D\'UN DÉPISTAGE';
    final verdictLabel = !hasFinishedTest ? defaultPending : verdict.statusLabel;
    final verdictColor = !hasFinishedTest ? PdfColors.orange800 : _verdictColor(verdict.status);

    final legalRefs = [
      localizations?.pdfLegalRef1 ??
          'Arrêté N° 001/MINT/MINSANTE du 15 janvier 2024 portant conditions d\'aptitude visuelle à la conduite au Cameroun.',
      localizations?.pdfLegalRef2 ??
          'Loi n° 2024/017 du 23 décembre 2024 fixant le régime de la protection des données à caractère personnel.',
      localizations?.pdfLegalRef3 ??
          'Loi n° 2010/012 du 21 décembre 2010 relative à la cybersécurité et à la protection des données au Cameroun.',
    ];

    final dateStr = _frDate(now);
    final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Text(
              localizations?.pdfRepubliqueCameroun ?? 'RÉPUBLIQUE DU CAMEROUN',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            pw.Text(
              localizations?.pdfDeviseCameroun ?? 'Paix — Travail — Patrie',
              style: pw.TextStyle(
                fontSize: 10,
                fontStyle: pw.FontStyle.italic,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Divider(),
          ],
        ),
        footer: (context) => pw.Column(
          children: [
            pw.Divider(),
            pw.SizedBox(height: 4),
            pw.Text(
              localizations?.pdfFooterText(dateStr, timeStr, context.pageNumber, context.pagesCount) ??
                  'CareDrive-AI — Dépistage visuel réglementaire assisté par IA · Rapport généré le $dateStr à $timeStr · Page ${context.pageNumber}/${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey600),
            ),
          ],
        ),
        build: (context) => [
          pw.SizedBox(height: 6),
          pw.Text(
            localizations?.pdfCertificatAptitudeVisuelleTitle ?? 'CERTIFICAT D\'APTITUDE VISUELLE',
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blueGrey900,
            ),
          ),
          pw.Text(
            localizations?.pdfRefArrete ?? 'Réf. Arrêté N° 001/MINT/MINSANTE du 15/01/2024',
            textAlign: pw.TextAlign.center,
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 16),

          // ── identité du candidat ─────────────────────────────
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.blueGrey300),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _sectionTitle(localizations?.pdfIdentiteCandidatTitle ?? '1. Identité du candidat'),
                pw.SizedBox(height: 6),
                _infoRow(localizations?.pdfNumCni ?? 'N° CNI', candidate.nationalId),
                _infoRow(localizations?.pdfNom ?? 'Nom', candidate.lastName),
                _infoRow(localizations?.pdfPrenom ?? 'Prénom(s)', candidate.firstName),
                _infoRow(localizations?.pdfDateDeNaissance ?? 'Date de naissance', _frDate(candidate.birthDate)),
                _infoRow(localizations?.pdfSexe ?? 'Sexe', candidate.gender),
                _infoRow(localizations?.pdfRegion ?? 'Région', candidate.region),
                _infoRow(localizations?.pdfNumPermis ?? 'N° permis', candidate.drivingLicenseNumber),
                _infoRow(
                  localizations?.pdfClasseVisee ?? 'Classe visée',
                  '${candidate.licenseClassTargeted.code} — ${candidate.licenseClassTargeted.label}',
                ),
                _infoRow(
                  localizations?.pdfCorrectionOptique ?? 'Correction optique',
                  candidate.hasSpectaclesCorrection
                      ? (localizations?.pdfOuiLunettesLentilles ?? 'Oui (lunettes / lentilles)')
                      : (localizations?.pdfNon ?? 'Non'),
                ),
                _infoRow(
                  localizations?.pdfOeilUniqueMonophtalmie ?? 'Œil unique (monophtalmie)',
                  candidate.isMonophtalmie ? (localizations?.pdfOui ?? 'Oui') : (localizations?.pdfNon ?? 'Non'),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),

          // ── protocole clinique ───────────────────────────────
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.blueGrey300),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _sectionTitle(localizations?.pdfResultatsEpreuvesTitle ?? '2. Résultats des épreuves'),
                pw.SizedBox(height: 6),
                _infoRow(localizations?.pdfDateExamen ?? 'Date de l\'examen', _frDate(testedAt)),
                _infoRow(
                  localizations?.pdfDistanceTravail ?? 'Distance de travail',
                  '${workingDistanceCm.toStringAsFixed(0)} cm',
                ),
                _infoRow(
                  localizations?.pdfAcuiteVisuelleOd ?? 'Acuité visuelle OD',
                  '${session.measuredAcuityOD.toStringAsFixed(2)} (décimal) · ${session.scoreOD.toStringAsFixed(1)}/10',
                ),
                _infoRow(
                  localizations?.pdfAcuiteVisuelleOg ?? 'Acuité visuelle OG',
                  '${session.measuredAcuityOG.toStringAsFixed(2)} (décimal) · ${session.scoreOG.toStringAsFixed(1)}/10',
                ),
                if (session.lowVisionOD != null)
                  _infoRow(
                    localizations?.pdfBasseVisionOd ?? 'Basse vision OD',
                    session.lowVisionOD!.allPassed
                        ? (localizations?.pdfConservee ?? 'PL / CD≥3 / MD — conservée')
                        : (localizations?.pdfNonConservee ?? 'Non conservée'),
                  ),
                if (session.lowVisionOG != null)
                  _infoRow(
                    localizations?.pdfBasseVisionOg ?? 'Basse vision OG',
                    session.lowVisionOG!.allPassed
                        ? (localizations?.pdfConservee ?? 'PL / CD≥3 / MD — conservée')
                        : (localizations?.pdfNonConservee ?? 'Non conservée'),
                  ),
                if (session.nearVisionOD != null)
                  _infoRow(
                    localizations?.pdfVisionDePresOd ?? 'Vision de près OD (Parinaud 2)',
                    session.nearVisionOD!.allPassed
                        ? (localizations?.pdfReussie ?? 'Réussie')
                        : (localizations?.pdfEchec ?? 'Échec'),
                  ),
                if (session.nearVisionOG != null)
                  _infoRow(
                    localizations?.pdfVisionDePresOg ?? 'Vision de près OG (Parinaud 2)',
                    session.nearVisionOG!.allPassed
                        ? (localizations?.pdfReussie ?? 'Réussie')
                        : (localizations?.pdfEchec ?? 'Échec'),
                  ),
                if (session.visualFieldOD != null)
                  _infoRow(
                    localizations?.pdfChampVisuelOd ?? 'Champ visuel OD',
                    '${session.visualFieldOD!.horizontalExtentDeg}° / ±${session.visualFieldOD!.verticalUpDeg}°',
                  ),
                if (session.visualFieldOG != null)
                  _infoRow(
                    localizations?.pdfChampVisuelOg ?? 'Champ visuel OG',
                    '${session.visualFieldOG!.horizontalExtentDeg}° / ±${session.visualFieldOG!.verticalUpDeg}°',
                  ),
                if (session.colorVisionResults.isNotEmpty)
                  _infoRow(
                    localizations?.pdfVisionDesCouleurs ?? 'Vision des couleurs',
                    '${session.colorVisionCorrectCount}/${session.colorVisionResults.length} cibles',
                  ),
                if (session.meanRecoveryTimeSeconds != null)
                  _infoRow(
                    localizations?.pdfEblouissementTrMoyen ?? 'Éblouissement — TR moyen',
                    '${session.meanRecoveryTimeSeconds!.toStringAsFixed(1)} s '
                        '(norme ≤ ${VisionThresholds.maxRecoveryTimeSeconds.toStringAsFixed(0)} s)',
                  ),
                if (session.cheatWarningsTriggered > 0)
                  _infoRow(
                    localizations?.pdfAlertesRecadrage ?? 'Alertes de recadrage',
                    '${session.cheatWarningsTriggered} (cheat_warnings_triggered)',
                  ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),

          // ── verdict réglementaire ─────────────────────────────
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: verdictColor.withValues(0.08, null, null, null),
              border: pw.Border.all(color: verdictColor),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _sectionTitle(localizations?.pdfDecisionTitle ?? '3. Décision'),
                pw.SizedBox(height: 6),
                pw.Row(
                  children: [
                    pw.Text(
                      localizations?.pdfVerdictReglementaire ?? 'VERDICT RÉGLEMENTAIRE : ',
                      style: pw.TextStyle(
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      verdictLabel,
                      style: pw.TextStyle(
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold,
                        color: verdictColor,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 8),
                for (final item in verdict.items)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 4),
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          item.isFailure ? '● ' : '✓ ',
                          style: pw.TextStyle(
                            color: item.isFailure
                                ? PdfColors.red700
                                : PdfColors.green700,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Expanded(
                          child: pw.Text(
                            '[${item.code}] ${item.label} — ${item.detail}',
                            style: pw.TextStyle(
                              fontSize: 9,
                              color: item.isFailure
                                  ? PdfColors.red900
                                  : PdfColors.black,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (verdict.needsCorrection) ...[
                  pw.SizedBox(height: 6),
                  pw.Text(
                    verdict.correctionMention,
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                      fontStyle: pw.FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
          pw.SizedBox(height: 12),

          // ── mentions réglementaires ───────────────────────────
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _sectionTitle(localizations?.pdfReferencesReglementairesTitle ?? '4. Références réglementaires'),
                pw.SizedBox(height: 6),
                for (final ref in legalRefs)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 4),
                    child: pw.Text(
                      '· $ref',
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                  ),
                pw.SizedBox(height: 6),
                pw.Text(
                  localizations?.pdfDisclaimer ??
                      'Document généré par le dépistage visuel assisté par IA CareDrive-AI. Les données à caractère personnel sont traitées conformément à la Loi n° 2024/017.',
                  style: pw.TextStyle(fontSize: 8, fontStyle: pw.FontStyle.italic),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 24),

          // ── signatures ───────────────────────────────────────
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      localizations?.pdfNomDuCandidat(name) ?? 'Nom du candidat : $name',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                    pw.SizedBox(height: 40),
                    pw.Divider(color: PdfColors.grey500),
                    pw.Text(
                      localizations?.pdfSignatureCandidat ?? 'Signature du candidat',
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 40),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      localizations?.pdfAgentMedecinHabilite ?? 'Agent / médecin habilité',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                    pw.SizedBox(height: 40),
                    pw.Divider(color: PdfColors.grey500),
                    pw.Text(
                      localizations?.pdfSignatureEtCachetAutorite ?? 'Signature et cachet de l\'autorité',
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return doc;
  }

  Future<File> generate({
    required AptitudeVerdict verdict,
    required TestSession session,
    required DriverCandidate candidate,
    required DateTime testedAt,
    required double workingDistanceCm,
    AppLocalizations? localizations,
  }) async {
    final doc = await buildDocument(
      verdict: verdict,
      session: session,
      candidate: candidate,
      testedAt: testedAt,
      workingDistanceCm: workingDistanceCm,
      localizations: localizations,
    );
    return _save(doc, candidate, DateTime.now());
  }

  Future<File> _save(pw.Document doc, DriverCandidate candidate, DateTime now) async {
    final dir = await getApplicationDocumentsDirectory();
    final safe = (candidate.lastName + candidate.firstName)
        .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')
        .toLowerCase();
    final fileName =
        'caredrive_aptitude_${safe}_${now.year}${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}.pdf';
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(await doc.save());
    return file;
  }

  pw.Widget _sectionTitle(String text) => pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 11,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.blueGrey900,
        ),
      );

  pw.Widget _infoRow(String label, String value) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 3),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(
              width: 170,
              child: pw.Text(
                label,
                style: pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.grey700,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.Expanded(
              child: pw.Text(value, style: const pw.TextStyle(fontSize: 9)),
            ),
          ],
        ),
      );

  PdfColor _verdictColor(AptitudeStatus status) {
    switch (status) {
      case AptitudeStatus.apte:
        return PdfColors.green700;
      case AptitudeStatus.conditionnel:
        return PdfColors.amber800;
      case AptitudeStatus.inapte:
        return PdfColors.red700;
    }
  }

  String _candidateLine(DriverCandidate candidate) =>
      '${candidate.lastName} ${candidate.firstName}';

  static String _frDate(DateTime d) {
    const months = [
      'janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet',
      'août', 'septembre', 'octobre', 'novembre', 'décembre',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }
}
