import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/guided_tour_provider.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';
import '../../../../core/widgets/interactive_app_tutorial_overlay.dart';
import '../providers/screening_verdict_provider.dart';
import '../providers/test_session_provider.dart';
import '../providers/fatigue_provider.dart';
import '../../domain/entities/driver_candidate.dart';
import '../../domain/entities/test_entities.dart';
import '../../domain/services/scoring_engine.dart';
class MedicalCertificateScreen extends ConsumerStatefulWidget {
  const MedicalCertificateScreen({super.key});

  static List<TutorialStepInfo> _getCertificateSteps(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return [
      TutorialStepInfo(
        title: l10n.attestationMedicaleReglementaire,
        description:
            'Document officiel scellé reprenant l\'ensemble des épreuves visuelles conformément à l\'Arrêté 001/MINT/MINSANTE.',
        icon: Icons.article_rounded,
        targetAlignment: const Alignment(0, -0.4),
        targetHeightRatio: 0.35,
      ),
      TutorialStepInfo(
        title: l10n.qrCodeInfalsifiable,
        description:
            'Contrôle immédiat et vérification instantanée par les autorités via QR Code chiffré.',
        icon: Icons.qr_code_2_rounded,
        targetAlignment: const Alignment(0, 0.25),
        targetHeightRatio: 0.2,
      ),
      TutorialStepInfo(
        title: l10n.passageAuProfil,
        description:
            'Passez à la dernière étape du guide interactif pour consulter la gestion de votre profil et compte utilisateur.',
        icon: Icons.account_circle_rounded,
        targetAlignment: const Alignment(0, 0.65),
        targetHeightRatio: 0.18,
      ),
    ];
  }

  @override
  ConsumerState<MedicalCertificateScreen> createState() =>
      _MedicalCertificateScreenState();
}

class _MedicalCertificateScreenState
    extends ConsumerState<MedicalCertificateScreen> {
  int _selectedCertificateIndex = 0; // 0: Normal Regulatory, 1: Fatigue Test

  @override
  Widget build(BuildContext context) {
    final verdictState = ref.watch(screeningVerdictProvider);
    final sessionState = ref.watch(testSessionProvider);
    final fatigueState = ref.watch(fatigueProvider);
    final tourStage = ref.watch(guidedTourProvider);
    final isTourActive = tourStage == GuidedTourStage.certificates;

    final hasFinishedTest = sessionState.isFinished ||
        sessionState.letterTestsOD.isNotEmpty ||
        sessionState.letterTestsOG.isNotEmpty ||
        verdictState.items.isNotEmpty;

    final status = verdictState.items.isNotEmpty ? verdictState.status : sessionState.aptitude;
    final isEnAttente = !hasFinishedTest;
    final isApte = hasFinishedTest && status == AptitudeStatus.apte;
    final isConditionnel = hasFinishedTest && status == AptitudeStatus.conditionnel;

    final candidate = ref.watch(candidateProvider);
    if (candidate == null) {
      return DesktopAdaptiveScaffold(
        currentIndex: 3,
        maxContentWidth: 760,
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(AppLocalizations.of(context)!.attestationsCertificats,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: () => context.canPop() ? context.pop() : context.go('/dashboard'),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.person_off_rounded, size: 64, color: AppColors.textSecondary),
                const SizedBox(height: 16),
                const Text(
                  'Aucun candidat enregistré',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textMain),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Veuillez enregistrer ou sélectionner un candidat avant de consulter ou d\'exporter le certificat.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () => context.push('/identification'),
                  icon: const Icon(Icons.person_add_rounded),
                  label: const Text('Enregistrer un candidat'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryNavy,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Stack(
      children: [
        DesktopAdaptiveScaffold(
          currentIndex: 3,
          maxContentWidth: 920,
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text(AppLocalizations.of(context)!.attestationsCertificats,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: () => context.canPop() ? context.pop() : context.go('/dashboard'),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // ── Switch Bar for Certificate Selection ─────────────
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.primaryNavy.withValues(alpha: 0.15)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedCertificateIndex = 0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: _selectedCertificateIndex == 0
                                  ? AppColors.primary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.verified_user_rounded,
                                  size: 18,
                                  color: _selectedCertificateIndex == 0
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    AppLocalizations.of(context)!.testReglementaire,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: _selectedCertificateIndex == 0
                                          ? Colors.white
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedCertificateIndex = 1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: _selectedCertificateIndex == 1
                                  ? AppColors.secondary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.bolt_rounded,
                                  size: 18,
                                  color: _selectedCertificateIndex == 1
                                      ? AppColors.primaryNavy
                                      : AppColors.textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    AppLocalizations.of(context)!.fatigueVisuelle,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: _selectedCertificateIndex == 1
                                          ? AppColors.primaryNavy
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── Selected Certificate View ────────────────────────
                if (_selectedCertificateIndex == 0)
                  _buildRegulatoryCertificateView(
                    context,
                    candidate: candidate,
                    sessionState: sessionState,
                    verdictState: verdictState,
                    hasFinishedTest: hasFinishedTest,
                    isEnAttente: isEnAttente,
                    isApte: isApte,
                    isConditionnel: isConditionnel,
                  )
                else
                  _buildFatigueCertificateView(
                    context,
                    candidate: candidate,
                    fatigueResult: fatigueState.lastResult,
                  ),
              ],
            ),
          ),
        ),

        if (isTourActive)
          GuidedTourOverlay(
            steps: MedicalCertificateScreen._getCertificateSteps(context),
            stageLabel: 'CERTIFICAT',
            nextPageButtonLabel: '→ Aller au Profil',
            onNextPage: () {
              ref.read(guidedTourProvider.notifier).goToStage(GuidedTourStage.profile);
              context.go('/profile');
            },
            onClose: () {
              ref.read(guidedTourProvider.notifier).completeTour();
            },
          ),
      ],
    );
  }

  // 📜 View 1: Regulatory Vision Test Certificate
  Widget _buildRegulatoryCertificateView(
    BuildContext context, {
    required DriverCandidate candidate,
    required TestSession sessionState,
    required AptitudeVerdict verdictState,
    required bool hasFinishedTest,
    required bool isEnAttente,
    required bool isApte,
    required bool isConditionnel,
  }) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade300),
            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
          ),
          child: Column(
            children: [
              const Text(
                'RÉPUBLIQUE DU CAMEROUN\nPaix — Travail — Patrie',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, height: 1.3, color: Colors.black87),
              ),
              const SizedBox(height: 8),
              Text(AppLocalizations.of(context)!.ministereDesTransportsMinistereDeLaSantePublique,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
              ),
              const Divider(height: 24, thickness: 1.5),
              Text(
                AppLocalizations.of(context)!.certificatDaptitudeVisuelleALaConduiteAutomobile,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primaryBlue),
              ),
              Text(
                AppLocalizations.of(context)!.conformeALarreteMinSante,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.black54),
              ),
              const SizedBox(height: 20),

              _buildSectionTitle(AppLocalizations.of(context)!.identiteDuConducteurDepisteSection),
              _buildDataRow(AppLocalizations.of(context)!.nomEtPrenomLabel, candidate.fullName.isEmpty || candidate.fullName == 'Non renseigné' ? AppLocalizations.of(context)!.nonRenseigne : candidate.fullName),
              _buildDataRow(AppLocalizations.of(context)!.nCniPasseportLabel, candidate.nationalId.isEmpty || candidate.nationalId == 'Non renseigné' ? AppLocalizations.of(context)!.nonRenseigne : candidate.nationalId),
              _buildDataRow(
                  AppLocalizations.of(context)!.dateDeNaissanceLabel,
                  (candidate.nationalId == 'Non renseigné' || candidate.nationalId.isEmpty)
                      ? AppLocalizations.of(context)!.nonRenseignee
                      : '${candidate.birthDate.day.toString().padLeft(2, '0')}/${candidate.birthDate.month.toString().padLeft(2, '0')}/${candidate.birthDate.year}'),
              _buildDataRow(AppLocalizations.of(context)!.permisDeConduireViseLabel, AppLocalizations.of(context)!.categorieLicense(candidate.licenseClassTargeted.code)),
              _buildDataRow(AppLocalizations.of(context)!.portDeVerresCorrecteursLabel, candidate.hasSpectaclesCorrection ? AppLocalizations.of(context)!.oui : AppLocalizations.of(context)!.non),
              const SizedBox(height: 16),

              _buildSectionTitle(AppLocalizations.of(context)!.syntheseDesEvaluationsCliniquesIaSection),
              _buildDataRow(
                AppLocalizations.of(context)!.acuiteVisuelleBinoculaireAvLabel,
                hasFinishedTest
                    ? 'OD : ${sessionState.scoreOD.toStringAsFixed(1)}/10 • OG : ${sessionState.scoreOG.toStringAsFixed(1)}/10'
                    : AppLocalizations.of(context)!.nonEvalueExamenEnAttente,
              ),
              _buildDataRow(
                'Score global de dépistage',
                hasFinishedTest
                    ? '${sessionState.overallScore.toStringAsFixed(0)} / 100'
                    : AppLocalizations.of(context)!.nonEvalue,
              ),
              _buildDataRow(
                AppLocalizations.of(context)!.visionBinoculaireDePresVpLabel,
                sessionState.nearVisionOD != null
                    ? (sessionState.nearVisionOD!.allPassed ? 'Réussie (P2)' : 'Échec P2')
                    : AppLocalizations.of(context)!.nonEvalue,
              ),
              _buildDataRow(
                AppLocalizations.of(context)!.champVisuelPeripheriqueCvLabel,
                sessionState.visualFieldOD != null
                    ? '${sessionState.visualFieldOD!.horizontalExtentDeg}° / ±${sessionState.visualFieldOD!.verticalUpDeg}°'
                    : AppLocalizations.of(context)!.nonEvalue,
              ),
              _buildDataRow(
                AppLocalizations.of(context)!.tempsDeRecuperationEblouissementLabel,
                sessionState.meanRecoveryTimeSeconds != null
                    ? '${sessionState.meanRecoveryTimeSeconds!.toStringAsFixed(1)} s'
                    : AppLocalizations.of(context)!.nonEvalue,
              ),
              _buildDataRow(
                AppLocalizations.of(context)!.visionChromatiqueIshiharaLabel,
                sessionState.colorVisionResults.isNotEmpty
                    ? '${sessionState.colorVisionCorrectCount} / ${sessionState.colorVisionResults.length} cibles'
                    : AppLocalizations.of(context)!.nonEvalue,
              ),
              const SizedBox(height: 16),

              _buildSectionTitle(AppLocalizations.of(context)!.decisionEtAptitudeReglementaireSection),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isEnAttente
                      ? Colors.orange.shade50
                      : isApte
                          ? Colors.green.shade50
                          : isConditionnel
                              ? Colors.amber.shade50
                              : Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isEnAttente
                        ? Colors.orange.shade700
                        : isApte
                            ? Colors.green
                            : isConditionnel
                                ? Colors.amber.shade800
                                : Colors.red,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      isEnAttente ? AppLocalizations.of(context)!.enAttenteDunDepistageUpper : (isApte ? AppLocalizations.of(context)!.apteALaConduiteUpper : (isConditionnel ? AppLocalizations.of(context)!.apteSousConditionsUpper : AppLocalizations.of(context)!.inapteConsultationRequiseUpper)),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isEnAttente
                            ? Colors.orange.shade900
                            : isApte
                                ? Colors.green.shade900
                                : isConditionnel
                                    ? Colors.amber.shade900
                                    : Colors.red.shade900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isEnAttente ? AppLocalizations.of(context)!.examenNonRealiseVeuillezEffectuer : (isApte ? AppLocalizations.of(context)!.leConducteurSatisfaitLensembleDesCriteres : (isConditionnel ? AppLocalizations.of(context)!.aptitudeSousConditionPortDeVerres : AppLocalizations.of(context)!.controleComplementaireOphtalmologiqueObligatoire)),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, color: Colors.black87),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: Colors.amber, size: 22),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Rapport de dépistage - document non signé ne remplaçant pas un certificat délivré par un professionnel habilité.',
                        style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.black87),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                label: const Text('Voir le certificat'),
                icon: const Icon(Icons.visibility_rounded),
                onPressed: () => context.push('/certificat-pdf'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  foregroundColor: AppColors.primaryNavy,
                  side: const BorderSide(color: AppColors.primaryNavy),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                label: const Text('Exporter le PDF'),
                icon: const Icon(Icons.picture_as_pdf_rounded),
                onPressed: () => context.push('/certificat-pdf'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: AppColors.primaryNavy,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ⚡ View 2: Visual Fatigue Certificate
  Widget _buildFatigueCertificateView(
    BuildContext context, {
    required DriverCandidate candidate,
    required VisualFatigueResult? fatigueResult,
  }) {
    final hasResult = fatigueResult != null;
    final score = fatigueResult?.fatigueIndex ?? 0.0;
    final levelLabel = fatigueResult?.fatigueLevelLabel ?? 'Non Évalué';

    final isSansFatigue = hasResult && score < 35;
    final isFatigueModeree = hasResult && score >= 35 && score < 65;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade300),
            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
          ),
          child: Column(
            children: [
              const Text(
                'RÉPUBLIQUE DU CAMEROUN\nPaix — Travail — Patrie',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, height: 1.3, color: Colors.black87),
              ),
              const SizedBox(height: 8),
              Text(AppLocalizations.of(context)!.caredriveAiClinicalServicesFatigueScreeningModule,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
              ),
              const Divider(height: 24, thickness: 1.5),
              Text(
                AppLocalizations.of(context)!.attestationDevaluationDeLaFatigueVisuelle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.secondary),
              ),
              Text(AppLocalizations.of(context)!.protocoleTriEpreuveCffContrasteLandoltVitesseDe,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.black54),
              ),
              const SizedBox(height: 20),

              _buildSectionTitle(AppLocalizations.of(context)!.identificationDuConducteurSection),
              _buildDataRow('Nom & Prénom', candidate.fullName),
              _buildDataRow('Permis de Conduire Visé', 'Catégorie ${candidate.licenseClassTargeted.code}'),
              _buildDataRow(
                'Date & Heure d\'Évaluation',
                hasResult
                    ? '${fatigueResult.testedAt.day}/${fatigueResult.testedAt.month}/${fatigueResult.testedAt.year} à ${fatigueResult.testedAt.hour}h${fatigueResult.testedAt.minute.toString().padLeft(2, '0')}'
                    : 'Non réalisée',
              ),
              const SizedBox(height: 16),

              _buildSectionTitle(AppLocalizations.of(context)!.indicateursPhysioVisuelsMesuresSection),
              _buildDataRow(
                'Indice VFI (Visual Fatigue Index)',
                hasResult ? '${score.toStringAsFixed(0)}% — $levelLabel' : 'Non évalué',
              ),
              _buildDataRow(
                'Seuil CFF (Clignotement Rétinien)',
                hasResult
                    ? '${fatigueResult.cff.thresholdHz.toStringAsFixed(1)} Hz (Baisse : ${fatigueResult.cff.fatigueDropPercentage.toStringAsFixed(1)}%)'
                    : 'Non évalué',
              ),
              _buildDataRow(
                'Sensibilité au Contraste (Landolt)',
                hasResult
                    ? 'Min : ${fatigueResult.contrast.minContrastPercentage.toInt()}% | TR : ${fatigueResult.contrast.meanReactionTimeMs.round()} ms'
                    : 'Non évalué',
              ),
              _buildDataRow(
                'Vitesse & Précision de Lecture',
                hasResult
                    ? '${fatigueResult.reading.wpm.round()} mots/min | Détection : ${fatigueResult.reading.anomalyAccuracy.round()}%'
                    : 'Non évalué',
              ),
              const SizedBox(height: 16),

              _buildSectionTitle(AppLocalizations.of(context)!.bilanPostEffortEtAptitudeImmediateSection),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: !hasResult
                      ? Colors.orange.shade50
                      : isSansFatigue
                          ? Colors.green.shade50
                          : isFatigueModeree
                              ? Colors.amber.shade50
                              : Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: !hasResult
                        ? Colors.orange.shade700
                        : isSansFatigue
                            ? Colors.green
                            : isFatigueModeree
                                ? Colors.amber.shade800
                                : Colors.red,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      !hasResult ? AppLocalizations.of(context)!.testDeFatigueNonEffectueUpper : (isSansFatigue ? AppLocalizations.of(context)!.capaciteVisuelleOptimaleUpper : (isFatigueModeree ? AppLocalizations.of(context)!.fatigueModereePauseConseilleeUpper : AppLocalizations.of(context)!.fatigueSeverePauseImperativeUpper)),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: !hasResult
                            ? Colors.orange.shade900
                            : isSansFatigue
                                ? Colors.green.shade900
                                : isFatigueModeree
                                    ? Colors.amber.shade900
                                    : Colors.red.shade900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      !hasResult ? AppLocalizations.of(context)!.veuillezEffectuerLeTestDeFatigueVisuelle : (isSansFatigue ? AppLocalizations.of(context)!.aucuneDegradationRetinienneOuAstenopie : (isFatigueModeree ? AppLocalizations.of(context)!.uneBaisseDeReactiviteVisuelleEstDetectee : AppLocalizations.of(context)!.astenopieSevereEtBaisseCritique)),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, color: Colors.black87),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: Colors.amber, size: 22),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Rapport de dépistage de fatigue - document non signé ne remplaçant pas un certificat médical habilité.',
                        style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.black87),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                label: const Text('Voir le rapport'),
                icon: const Icon(Icons.visibility_rounded),
                onPressed: () => context.push('/certificat-pdf'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  foregroundColor: AppColors.secondary,
                  side: const BorderSide(color: AppColors.secondary),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                label: const Text('Exporter le PDF'),
                icon: const Icon(Icons.picture_as_pdf_rounded),
                onPressed: () => context.push('/certificat-pdf'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: AppColors.secondary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10, top: 4),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primaryBlue),
      ),
    );
  }

  Widget _buildDataRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textDark),
            ),
          ),
        ],
      ),
    );
  }
}
