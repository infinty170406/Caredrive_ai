import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../vision_test/domain/entities/driver_candidate.dart';
import '../../../vision_test/domain/entities/test_entities.dart';
import '../../../vision_test/domain/services/scoring_engine.dart';

/// Type de rapport transmis à l'administrateur.
enum AdminReportType {
  visionScreening,
  visualFatigue,
}

/// Rapport consolidé d'un examen conducteur reçu par l'administrateur.
class AdminTestReport {
  final String id;
  final AdminReportType reportType;
  final DateTime createdAt;
  final bool isRead;
  final bool emailNotified;

  // Identité du conducteur
  final String candidateName;
  final String candidateEmail;
  final String phoneNumber;
  final String nationalId;
  final String licenseClass;
  final String region;

  // Verdict & score principal
  final String verdictStatus; // APTE / CONDITIONNEL / INAPTE / FAIBLE / MODÉRÉE / ÉLEVÉE
  final double overallScore;
  final bool isAlert; // true si INAPTE ou fatigue élevée

  // Métriques dépistage visuel
  final double? scoreOD;
  final double? scoreOG;
  final int? visualFieldODDeg;
  final int? visualFieldOGDeg;
  final double? glareRecoverySeconds;
  final String? colorVisionSummary;

  // Métriques fatigue visuelle (VFI)
  final double? fatigueIndex;
  final double? cffHz;
  final double? minContrastPercent;
  final double? wordsPerMinute;

  // Détails textuels
  final String summaryText;
  final List<String> verdictDetails;

  const AdminTestReport({
    required this.id,
    required this.reportType,
    required this.createdAt,
    this.isRead = false,
    this.emailNotified = false,
    required this.candidateName,
    this.candidateEmail = '',
    this.phoneNumber = '',
    this.nationalId = '',
    this.licenseClass = 'B',
    this.region = '',
    required this.verdictStatus,
    required this.overallScore,
    this.isAlert = false,
    this.scoreOD,
    this.scoreOG,
    this.visualFieldODDeg,
    this.visualFieldOGDeg,
    this.glareRecoverySeconds,
    this.colorVisionSummary,
    this.fatigueIndex,
    this.cffHz,
    this.minContrastPercent,
    this.wordsPerMinute,
    this.summaryText = '',
    this.verdictDetails = const [],
  });

  String get reportTypeLabel => reportType == AdminReportType.visualFatigue
      ? 'Fatigue Visuelle (VFI)'
      : 'Dépistage Réglementaire';

  AdminTestReport copyWith({
    bool? isRead,
    bool? emailNotified,
  }) {
    return AdminTestReport(
      id: id,
      reportType: reportType,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
      emailNotified: emailNotified ?? this.emailNotified,
      candidateName: candidateName,
      candidateEmail: candidateEmail,
      phoneNumber: phoneNumber,
      nationalId: nationalId,
      licenseClass: licenseClass,
      region: region,
      verdictStatus: verdictStatus,
      overallScore: overallScore,
      isAlert: isAlert,
      scoreOD: scoreOD,
      scoreOG: scoreOG,
      visualFieldODDeg: visualFieldODDeg,
      visualFieldOGDeg: visualFieldOGDeg,
      glareRecoverySeconds: glareRecoverySeconds,
      colorVisionSummary: colorVisionSummary,
      fatigueIndex: fatigueIndex,
      cffHz: cffHz,
      minContrastPercent: minContrastPercent,
      wordsPerMinute: wordsPerMinute,
      summaryText: summaryText,
      verdictDetails: verdictDetails,
    );
  }

  /// Construit un rapport Admin à partir d'un dépistage visuel réglementaire terminé.
  factory AdminTestReport.fromVisionScreening({
    required String sessionId,
    required DriverCandidate candidate,
    required TestSession session,
    required AptitudeVerdict verdict,
    String candidateEmail = '',
  }) {
    final statusUpper = verdict.statusLabel().toUpperCase();
    final isAlert = verdict.status == AptitudeStatus.inapte;
    final details = verdict.items
        .map((i) => '${i.compliant ? "✓" : "✗"} [${i.code}] ${i.label} : ${i.detail}')
        .toList();

    final summary = StringBuffer()
      ..writeln('Dépistage Visuel Réglementaire — $statusUpper (${session.overallScore.round()}%)')
      ..writeln('Conducteur : ${candidate.fullName.isNotEmpty ? candidate.fullName : "Candidat"} (Permis ${candidate.licenseClassTargeted.code})')
      ..writeln('Acuité OD : ${session.scoreOD.toStringAsFixed(1)}/10 | Acuité OG : ${session.scoreOG.toStringAsFixed(1)}/10');
    if (session.visualFieldOD != null || session.visualFieldOG != null) {
      summary.writeln(
        'Champ visuel : OD ${session.visualFieldOD?.horizontalExtentDeg ?? "-"}° / OG ${session.visualFieldOG?.horizontalExtentDeg ?? "-"}°',
      );
    }
    if (session.meanRecoveryTimeSeconds != null) {
      summary.writeln(
        'Éblouissement TR : ${session.meanRecoveryTimeSeconds!.toStringAsFixed(1)} s',
      );
    }
    summary.writeln(
      'Couleurs : ${session.colorVisionCorrectCount}/${session.colorVisionResults.length}',
    );

    return AdminTestReport(
      id: sessionId,
      reportType: AdminReportType.visionScreening,
      createdAt: DateTime.now(),
      isRead: false,
      candidateName: candidate.fullName.isNotEmpty ? candidate.fullName : 'Conducteur',
      candidateEmail: candidateEmail,
      phoneNumber: candidate.phoneNumber,
      nationalId: candidate.nationalId,
      licenseClass: candidate.licenseClassTargeted.code,
      region: candidate.region,
      verdictStatus: statusUpper,
      overallScore: session.overallScore,
      isAlert: isAlert,
      scoreOD: session.scoreOD,
      scoreOG: session.scoreOG,
      visualFieldODDeg: session.visualFieldOD?.horizontalExtentDeg,
      visualFieldOGDeg: session.visualFieldOG?.horizontalExtentDeg,
      glareRecoverySeconds: session.meanRecoveryTimeSeconds,
      colorVisionSummary:
          '${session.colorVisionCorrectCount}/${session.colorVisionResults.length}',
      summaryText: summary.toString().trim(),
      verdictDetails: details,
    );
  }

  /// Construit un rapport Admin à partir d'un bilan de fatigue visuelle (VFI).
  factory AdminTestReport.fromVisualFatigue({
    required VisualFatigueResult result,
    required String candidateName,
    String candidateEmail = '',
    String phoneNumber = '',
    String nationalId = '',
    String licenseClass = 'B',
    String region = '',
    String? aiSummary,
  }) {
    final id = 'VFI-${result.testedAt.millisecondsSinceEpoch}';
    final levelUpper = result.fatigueLevelLabel.toUpperCase();
    final isAlert = result.fatigueIndex >= 50.0;

    final details = <String>[
      'Indice de Fatigue Visuelle (VFI) : ${result.fatigueIndex.toStringAsFixed(1)} % ($levelUpper)',
      'Seuil CFF (Fusion lumineuse) : ${result.cff.thresholdHz.toStringAsFixed(1)} Hz',
      'Sensibilité au contraste min : ${result.contrast.minContrastPercentage.toStringAsFixed(0)} %',
      'Vitesse de lecture : ${result.reading.wpm.toStringAsFixed(0)} mots/min',
      if (aiSummary != null && aiSummary.trim().isNotEmpty) 'Analyse IA : ${aiSummary.trim()}',
    ];

    final summary = StringBuffer()
      ..writeln('Bilan de Fatigue Visuelle (VFI) — $levelUpper (${result.fatigueIndex.round()}%)')
      ..writeln('Conducteur : $candidateName (Permis $licenseClass)')
      ..writeln('CFF : ${result.cff.thresholdHz.toStringAsFixed(1)} Hz | Contraste : ${result.contrast.minContrastPercentage.toStringAsFixed(0)}% | Lecture : ${result.reading.wpm.toStringAsFixed(0)} mpm');

    return AdminTestReport(
      id: id,
      reportType: AdminReportType.visualFatigue,
      createdAt: result.testedAt,
      isRead: false,
      candidateName: candidateName.isNotEmpty ? candidateName : 'Conducteur',
      candidateEmail: candidateEmail,
      phoneNumber: phoneNumber,
      nationalId: nationalId,
      licenseClass: licenseClass,
      region: region,
      verdictStatus: levelUpper,
      overallScore: (100.0 - result.fatigueIndex).clamp(0.0, 100.0),
      isAlert: isAlert,
      fatigueIndex: result.fatigueIndex,
      cffHz: result.cff.thresholdHz,
      minContrastPercent: result.contrast.minContrastPercentage,
      wordsPerMinute: result.reading.wpm,
      summaryText: summary.toString().trim(),
      verdictDetails: details,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'reportType': reportType.name,
        'createdAt': createdAt.toIso8601String(),
        'isRead': isRead,
        'emailNotified': emailNotified,
        'candidateName': candidateName,
        'candidateEmail': candidateEmail,
        'phoneNumber': phoneNumber,
        'nationalId': nationalId,
        'licenseClass': licenseClass,
        'region': region,
        'verdictStatus': verdictStatus,
        'overallScore': overallScore,
        'isAlert': isAlert,
        'scoreOD': scoreOD,
        'scoreOG': scoreOG,
        'visualFieldODDeg': visualFieldODDeg,
        'visualFieldOGDeg': visualFieldOGDeg,
        'glareRecoverySeconds': glareRecoverySeconds,
        'colorVisionSummary': colorVisionSummary,
        'fatigueIndex': fatigueIndex,
        'cffHz': cffHz,
        'minContrastPercent': minContrastPercent,
        'wordsPerMinute': wordsPerMinute,
        'summaryText': summaryText,
        'verdictDetails': verdictDetails,
      };

  factory AdminTestReport.fromJson(Map<String, dynamic> json) {
    DateTime parsedDate = DateTime.now();
    final rawDate = json['createdAt'];
    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    }

    final rawDetails = json['verdictDetails'];
    final details = rawDetails is List
        ? rawDetails.map((e) => e.toString()).toList()
        : const <String>[];

    return AdminTestReport(
      id: json['id'] as String? ?? 'RPT-${parsedDate.millisecondsSinceEpoch}',
      reportType: AdminReportType.values.firstWhere(
        (t) => t.name == json['reportType'],
        orElse: () => AdminReportType.visionScreening,
      ),
      createdAt: parsedDate,
      isRead: json['isRead'] as bool? ?? false,
      emailNotified: json['emailNotified'] as bool? ?? false,
      candidateName: json['candidateName'] as String? ?? 'Conducteur',
      candidateEmail: json['candidateEmail'] as String? ?? '',
      phoneNumber: json['phoneNumber'] as String? ?? '',
      nationalId: json['nationalId'] as String? ?? '',
      licenseClass: json['licenseClass'] as String? ?? 'B',
      region: json['region'] as String? ?? '',
      verdictStatus: json['verdictStatus'] as String? ?? 'INCONNU',
      overallScore: (json['overallScore'] as num?)?.toDouble() ?? 0.0,
      isAlert: json['isAlert'] as bool? ?? false,
      scoreOD: (json['scoreOD'] as num?)?.toDouble(),
      scoreOG: (json['scoreOG'] as num?)?.toDouble(),
      visualFieldODDeg: (json['visualFieldODDeg'] as num?)?.toInt(),
      visualFieldOGDeg: (json['visualFieldOGDeg'] as num?)?.toInt(),
      glareRecoverySeconds: (json['glareRecoverySeconds'] as num?)?.toDouble(),
      colorVisionSummary: json['colorVisionSummary'] as String?,
      fatigueIndex: (json['fatigueIndex'] as num?)?.toDouble(),
      cffHz: (json['cffHz'] as num?)?.toDouble(),
      minContrastPercent: (json['minContrastPercent'] as num?)?.toDouble(),
      wordsPerMinute: (json['wordsPerMinute'] as num?)?.toDouble(),
      summaryText: json['summaryText'] as String? ?? '',
      verdictDetails: details,
    );
  }
}
