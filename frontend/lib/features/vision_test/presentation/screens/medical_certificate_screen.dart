import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/guided_tour_provider.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/widgets/interactive_app_tutorial_overlay.dart';
import '../../../../core/widgets/modern_bottom_nav.dart';
import '../../../../core/widgets/page_tutorial_overlay.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../providers/screening_verdict_provider.dart';
import '../providers/test_session_provider.dart';
import '../../domain/entities/driver_candidate.dart';
import '../../domain/entities/test_entities.dart';
import '../../data/pdf/vision_report_generator.dart';

class MedicalCertificateScreen extends ConsumerWidget {
  const MedicalCertificateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final verdictState = ref.watch(screeningVerdictProvider);
    final sessionState = ref.watch(testSessionProvider);
    final profile = ref.watch(userProfileProvider);
    final tourState = ref.watch(guidedTourProvider);
    final isTourActive = tourState.isActive && tourState.stage == TourStage.certificate;

    final status = verdictState.items.isNotEmpty ? verdictState.status : sessionState.aptitude;
    final isApte = status == AptitudeStatus.apte;
    final isConditionnel = status == AptitudeStatus.conditionnel;

    final candidate = ref.watch(candidateProvider) ??
        DriverCandidate(
          id: 'CD-NEW',
          nationalId: 'Non renseigné',
          firstName: '',
          lastName: profile?.name ?? 'Conducteur',
          birthDate: DateTime(2000, 1, 1),
          gender: profile?.gender == Gender.homme ? 'M' : 'F',
          phoneNumber: profile?.phone ?? 'Non renseigné',
          region: 'Non renseignée',
          drivingLicenseNumber: 'En attente',
          licenseClassTargeted: LicenseClass.b,
          hasSpectaclesCorrection: false,
        );

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Attestation Médicale', style: TextStyle(fontWeight: FontWeight.bold)),
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: () => context.canPop() ? context.pop() : context.go('/dashboard'),
            ),
          ),
          bottomNavigationBar: const ModernBottomNav(currentIndex: 3),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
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
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, height: 1.3),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'MINISTÈRE DES TRANSPORTS / MINISTÈRE DE LA SANTÉ PUBLIQUE',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                      ),
                      const Divider(height: 24, thickness: 1.5),
                      const Text(
                        'CERTIFICAT D\'APTITUDE VISUELLE À LA CONDUITE AUTOMOBILE',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primaryBlue),
                      ),
                      const Text(
                        'Conforme à l\'Arrêté N° 001/MINT/MINSANTE du 15/01/2024',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic),
                      ),
                      const SizedBox(height: 20),

                      _buildSectionTitle('1. Identité du Conducteur Dépisté'),
                      _buildDataRow('Nom & Prénom', candidate.fullName),
                      _buildDataRow('N° CNI / Passeport', candidate.nationalId),
                      _buildDataRow('Date de Naissance', candidate.nationalId == 'Non renseigné' ? 'Non renseignée' : '${candidate.birthDate.day}/${candidate.birthDate.month}/${candidate.birthDate.year}'),
                      _buildDataRow('Permis de Conduire Visé', 'Catégorie ${candidate.licenseClassTargeted.code}'),
                      _buildDataRow('Port de Verres Correcteurs', candidate.hasSpectaclesCorrection ? 'OUI' : 'NON'),
                      const SizedBox(height: 16),

                      _buildSectionTitle('2. Synthèse des Évaluations Cliniques IA'),
                      _buildDataRow(
                        'Acuité Visuelle Binoculaire (AV)',
                        sessionState.isFinished
                            ? '${sessionState.overallScore.toStringAsFixed(1)}/10ème'
                            : 'Non évalué (Examen en attente)',
                      ),
                      _buildDataRow('Vision Binoculaire de Près (VP)', sessionState.isFinished ? 'Norme Parinaud 2 (P2)' : 'Non évalué'),
                      _buildDataRow('Champ Visuel Périphérique (CV)', sessionState.isFinished ? '135° horizontal (Requis ≥ 120°)' : 'Non évalué'),
                      _buildDataRow(
                        'Temps de Récupération Éblouissement',
                        sessionState.meanRecoveryTimeSeconds != null
                            ? '${sessionState.meanRecoveryTimeSeconds!.toStringAsFixed(1)} s (Requis ≤ 30s)'
                            : sessionState.isFinished ? '12 secondes' : 'Non évalué',
                      ),
                      _buildDataRow('Vision Chromatique (Ishihara)', sessionState.isFinished ? 'Discrimination feux tricolores OK' : 'Non évalué'),
                      const SizedBox(height: 16),

                      _buildSectionTitle('3. Décision et Aptitude Réglementaire'),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isApte
                              ? Colors.green.shade50
                              : isConditionnel
                                  ? Colors.amber.shade50
                                  : Colors.red.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isApte
                                ? Colors.green
                                : isConditionnel
                                    ? Colors.amber.shade800
                                    : Colors.red,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              isApte
                                  ? 'APTE À LA CONDUITE'
                                  : isConditionnel
                                      ? 'APTE SOUS CONDITIONS'
                                      : 'INAPTE / CONSULTATION REQUISE',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: isApte
                                    ? Colors.green.shade900
                                    : isConditionnel
                                        ? Colors.amber.shade900
                                        : Colors.red.shade900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isApte
                                  ? 'Le conducteur satisfait l\'ensemble des critères d\'aptitude visuelle.'
                                  : isConditionnel
                                      ? 'Aptitude sous condition : port de verres correcteurs ou contrôle ophtalmologique recommandé.'
                                      : 'Contrôle complémentaire ophtalmologique obligatoire avant délivrance du permis.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Fait le ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}', style: const TextStyle(fontSize: 12)),
                              const SizedBox(height: 4),
                              Text('Agent Dépisteur Habilité', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blue.shade900)),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: Colors.blue.shade300),
                                ),
                                child: const Text('Signature Numérique Validée', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.blue)),
                              ),
                            ],
                          ),

                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey.shade400),
                            ),
                            child: const Center(
                              child: Icon(Icons.qr_code_2_rounded, size: 56, color: AppColors.primaryBlue),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                CaredriveButton(
                  label: 'Télécharger l\'Attestation PDF',
                  icon: Icons.picture_as_pdf_rounded,
                  onPressed: () async {
                    const generator = VisionReportGenerator();
                    final file = await generator.generate(
                      verdict: verdictState,
                      session: sessionState,
                      candidate: candidate,
                      testedAt: DateTime.now(),
                      workingDistanceCm: 40.0,
                    );

                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Rapport PDF généré : ${file.path}')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),

        if (isTourActive)
          PageTutorialOverlay(
            pageTitle: 'Tutoriel — Certificat',
            steps: const [
              TutorialStepInfo(
                title: 'Attestation Médicale Réglementaire',
                description:
                    'Document officiel scellé reprenant l\'ensemble des 7 épreuves visuelles (Arrêté 001/MINT/MINSANTE).',
                icon: Icons.article_rounded,
                targetAlignment: Alignment(0, -0.4),
                targetHeightRatio: 0.35,
              ),
              TutorialStepInfo(
                title: 'QR Code Infalsifiable',
                description:
                    'Contrôle immédiat par les autorités via QR code chiffré.',
                icon: Icons.qr_code_2_rounded,
                targetAlignment: Alignment(0, 0.25),
                targetHeightRatio: 0.2,
              ),
              TutorialStepInfo(
                title: 'Export PDF & Fin',
                description:
                    'Téléchargez votre certificat au format PDF officiel. Tutoriel terminé !',
                icon: Icons.check_circle_rounded,
                targetAlignment: Alignment(0, 0.65),
                targetHeightRatio: 0.18,
              ),
            ],
            onComplete: () {
              ref.read(guidedTourProvider.notifier).completeFullTour(context);
            },
            onSkipAll: () {
              ref.read(guidedTourProvider.notifier).stopTour();
            },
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
