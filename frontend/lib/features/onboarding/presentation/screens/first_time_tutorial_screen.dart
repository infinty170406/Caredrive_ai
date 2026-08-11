import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/tutorial_storage_service.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/widgets/glass_card.dart';

class FirstTimeTutorialScreen extends ConsumerStatefulWidget {
  const FirstTimeTutorialScreen({super.key});

  @override
  ConsumerState<FirstTimeTutorialScreen> createState() => _FirstTimeTutorialScreenState();
}

class _FirstTimeTutorialScreenState extends ConsumerState<FirstTimeTutorialScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentIndex = 0;
  bool _cameraGranted = false;
  bool _storageGranted = false;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    final cam = await Permission.camera.status;
    final stor = await Permission.storage.status;
    if (mounted) {
      setState(() {
        _cameraGranted = cam.isGranted;
        _storageGranted = stor.isGranted;
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _finishTutorial({String targetRoute = '/dashboard'}) async {
    final storage = ref.read(tutorialStorageProvider);
    await storage.setTutorialCompleted(true);
    if (mounted) {
      context.go(targetRoute);
    }
  }

  void _nextPage() {
    if (_currentIndex < 8) {
      _pageController.animateToPage(
        _currentIndex + 1,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _finishTutorial();
    }
  }

  void _previousPage() {
    if (_currentIndex > 0) {
      _pageController.animateToPage(
        _currentIndex - 1,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  Future<void> _requestPermissions() async {
    final camStatus = await Permission.camera.request();
    final storStatus = await Permission.storage.request();
    if (mounted) {
      setState(() {
        _cameraGranted = camStatus.isGranted;
        _storageGranted = storStatus.isGranted;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            camStatus.isGranted
                ? 'Autorisations accordées avec succès !'
                : 'Certaines autorisations n\'ont pas été accordées.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top Navigation Bar (Back, Step Indicator & Skip) ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_currentIndex > 0)
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: AppColors.primaryNavy),
                      onPressed: _previousPage,
                    )
                  else
                    const SizedBox(width: 40),

                  // Step Counter Badge (e.g. 1/9)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primaryNavy.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.primaryNavy.withValues(alpha: 0.15)),
                    ),
                    child: Text(
                      'Étape ${_currentIndex + 1} sur 9',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryNavy,
                      ),
                    ),
                  ),

                  if (_currentIndex < 8)
                    TextButton(
                      onPressed: () => _finishTutorial(),
                      child: const Text(
                        'Passer',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    )
                  else
                    const SizedBox(width: 50),
                ],
              ),
            ),

            // ── PageView Screens ──
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() => _currentIndex = index);
                },
                children: [
                  _buildPage1Welcome(),
                  _buildPage2WhatIsCareDrive(),
                  _buildPage3HowAiWorks(),
                  _buildPage4EnvironmentPrep(),
                  _buildPage5Permissions(),
                  _buildPage6MedicalStepsTimeline(),
                  _buildPage7DashboardTour(),
                  _buildPage8SecurityPrivacy(),
                  _buildPage9ReadyToStart(),
                ],
              ),
            ),

            // ── Bottom Controller & Page Dots ──
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                children: [
                  // Dots Indicator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(9, (index) {
                      final isSelected = index == _currentIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: isSelected ? 24 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.primaryNavy : AppColors.outlineVariant,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 16),

                  // Bottom Action Buttons
                  if (_currentIndex < 8)
                    Row(
                      children: [
                        Expanded(
                          child: CaredriveButton(
                            label: 'Suivant',
                            icon: Icons.arrow_forward_rounded,
                            onPressed: _nextPage,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── ÉCRAN 1 — BIENVENUE ──
  Widget _buildPage1Welcome() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 20),
          ScaleTransition(
            scale: _pulseAnimation,
            child: Container(
              width: 140,
              height: 140,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.aiGradient,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryNavy.withValues(alpha: 0.3),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipOval(
                child: Container(
                  color: Colors.white,
                  child: Image.asset('assets/images/logo.png', fit: BoxFit.contain),
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          const Text(
            'Bienvenue sur CareDrive IA',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Votre assistant intelligent certifié pour l\'évaluation visuelle et l\'aptitude médicale des conducteurs.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 28),
          GlassCard(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.mainGreen.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.verified_rounded, color: AppColors.mainGreen, size: 24),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Text(
                    'Conforme aux normes du Ministère des Transports & de la Santé Publique.',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textMain),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── ÉCRAN 2 — QU'EST-CE QUE CAREDRIVE IA ? ──
  Widget _buildPage2WhatIsCareDrive() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(Icons.remove_red_eye_rounded, size: 64, color: AppColors.mainBlue),
          const SizedBox(height: 16),
          const Text(
            'Une intelligence artificielle au service de votre sécurité',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'CareDrive IA n\'est pas une application de navigation GPS. C\'est une plateforme médicale de dépistage visuel qui évalue scientifiquement votre vision au volant.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 24),
          _buildFeatureRow(
            Icons.center_focus_strong_rounded,
            'Caméra & Intelligence Artificielle',
            'Analyse automatisée sans équipement lourd à partir de votre smartphone.',
          ),
          const SizedBox(height: 12),
          _buildFeatureRow(
            Icons.medical_information_rounded,
            'Tests Médicaux Certifiés',
            'Épreuves d\'acuité, champ visuel, éblouissement et sensibilité au contraste.',
          ),
          const SizedBox(height: 12),
          _buildFeatureRow(
            Icons.drive_eta_rounded,
            'Aptitude au Permis de Conduire',
            'Délivrance instantanée de votre attestation réglementaire QR Code.',
          ),
        ],
      ),
    );
  }

  // ── ÉCRAN 3 — COMMENT FONCTIONNE L'IA ? ──
  Widget _buildPage3HowAiWorks() {
    final aiPoints = [
      ('Suivi dynamique du regard', Icons.remove_red_eye_outlined),
      ('Analyse de la position de la tête', Icons.face_retouching_natural_rounded),
      ('Vérification de la qualité des images & éclairage', Icons.wb_incandescent_outlined),
      ('Mesure en temps réel des performances visuelles', Icons.speed_rounded),
      ('Génération automatique des résultats certifiés', Icons.auto_awesome_rounded),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primaryNavy.withValues(alpha: 0.06),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.psychology_rounded, size: 56, color: AppColors.primaryNavy),
          ),
          const SizedBox(height: 16),
          const Text(
            'Votre examen est guidé par une IA',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Pendant toute l\'évaluation, l\'intelligence artificielle vous accompagne pas à pas :',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          GlassCard(
            child: Column(
              children: aiPoints.map((point) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.mainBlue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(point.$2, size: 18, color: AppColors.mainBlue),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          point.$1,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textMain),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ── ÉCRAN 4 — PRÉPARER L'ENVIRONNEMENT ──
  Widget _buildPage4EnvironmentPrep() {
    final prepItems = [
      ('Lumière adéquate', Icons.wb_sunny_outlined, 'Endroit bien éclairé'),
      ('Caméra propre', Icons.cleaning_services_outlined, 'Nettoyer l\'objectif'),
      ('Visage dégagé', Icons.face_outlined, 'Retirer lunettes de soleil'),
      ('Téléphone fixe', Icons.phonelink_setup_rounded, 'Maintenir l\'appareil stable'),
      ('Focus visuel', Icons.visibility_rounded, 'Fixer l\'écran durant le test'),
      ('Distance idéale', Icons.straighten_rounded, 'Se placer à 40 cm du téléphone'),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(Icons.tune_rounded, size: 56, color: AppColors.mainGreen),
          const SizedBox(height: 12),
          const Text(
            'Préparez votre environnement',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pour une précision médicale optimale, veillez aux conditions ci-dessous :',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),

          // Environment Status Indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.mainGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.mainGreen.withValues(alpha: 0.3)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle_rounded, size: 16, color: AppColors.mainGreen),
                SizedBox(width: 8),
                Text(
                  'Qualité de l\'environnement : Excellente',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.mainGreen),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Grid of 6 prep items
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 1.35,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: prepItems.length,
            itemBuilder: (context, index) {
              final item = prepItems[index];
              return GlassCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(item.$2, color: AppColors.primaryNavy, size: 22),
                    const SizedBox(height: 6),
                    Text(
                      item.$1,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.$3,
                      style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ── ÉCRAN 5 — AUTORISATIONS ──
  Widget _buildPage5Permissions() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(Icons.security_rounded, size: 56, color: AppColors.mainBlue),
          const SizedBox(height: 16),
          const Text(
            'Pourquoi demandons-nous ces autorisations ?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'CareDrive IA utilise les capteurs de votre appareil uniquement dans le cadre clinique de l\'examen.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          _buildPermissionCard(
            Icons.camera_alt_outlined,
            'Caméra',
            'Indispensable pour l\'analyse de l\'acuité et le suivi du regard.',
            _cameraGranted,
          ),
          const SizedBox(height: 12),
          _buildPermissionCard(
            Icons.folder_open_outlined,
            'Stockage',
            'Nécessaire pour enregistrer vos attestations médicales et rapports PDF.',
            _storageGranted,
          ),
          const SizedBox(height: 12),
          _buildPermissionCard(
            Icons.notifications_active_outlined,
            'Notifications',
            'Rappels discrets pour le renouvellement obligatoire de vos examens.',
            true,
          ),
          const SizedBox(height: 24),
          CaredriveButton(
            label: _cameraGranted && _storageGranted ? 'Autorisations Accordées' : 'Autoriser les Accès',
            icon: Icons.check_circle_outline_rounded,
            onPressed: _requestPermissions,
          ),
        ],
      ),
    );
  }

  // ── ÉCRAN 6 — LES ÉTAPES DU PARCOURS ──
  Widget _buildPage6MedicalStepsTimeline() {
    final timelineSteps = [
      ('1. Inscription & Profil', Icons.badge_outlined),
      ('2. Consentement Éclairé', Icons.gavel_rounded),
      ('3. Calibration Caméra IA', Icons.camera_alt_rounded),
      ('4. Vision de Loin (Snellen/E)', Icons.remove_red_eye_rounded),
      ('5. Vision de Près (Parinaud)', Icons.menu_book_rounded),
      ('6. Vision des Couleurs (Ishihara)', Icons.palette_rounded),
      ('7. Champ Visuel Périphérique', Icons.radar_rounded),
      ('8. Test d\'Éblouissement', Icons.wb_sunny_rounded),
      ('9. Analyse IA & Diagnostic', Icons.auto_awesome_rounded),
      ('10. Certificat Médical QR Code', Icons.workspace_premium_rounded),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(Icons.alt_route_rounded, size: 56, color: AppColors.primaryNavy),
          const SizedBox(height: 12),
          const Text(
            'Les Étapes de Votre Parcours',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            '10 étapes guidées pour valider l\'ensemble des exigences réglementaires de conduite.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: timelineSteps.map((step) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.mainGreen.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(step.$2, size: 16, color: AppColors.mainGreen),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        step.$1,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ── ÉCRAN 7 — VOTRE TABLEAU DE BORD ──
  Widget _buildPage7DashboardTour() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(Icons.dashboard_customize_rounded, size: 56, color: AppColors.mainBlue),
          const SizedBox(height: 12),
          const Text(
            'Votre Tableau de Bord Médical',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Accédez instantanément à toutes les fonctionnalités clés de CareDrive IA :',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          _buildTourCard(Icons.play_circle_fill_rounded, 'Démarrer un Examen', 'Lancez votre évaluation visuelle guidée par l\'IA.', AppColors.mainGreen),
          const SizedBox(height: 10),
          _buildTourCard(Icons.history_rounded, 'Historique des Tests', 'Consultez le suivi chronologique de vos résultats.', AppColors.mainBlue),
          const SizedBox(height: 10),
          _buildTourCard(Icons.workspace_premium_rounded, 'Certificats Officiels', 'Téléchargez votre attestation médicale sécurisée.', AppColors.primaryNavy),
          const SizedBox(height: 10),
          _buildTourCard(Icons.settings_suggest_rounded, 'Assistant & Paramètres', 'Ajustez le guidage vocal, l\'accessibilité et le compte.', AppColors.textSecondary),
        ],
      ),
    );
  }

  // ── ÉCRAN 8 — CONFIDENTIALITÉ & SÉCURITÉ ──
  Widget _buildPage8SecurityPrivacy() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(Icons.verified_user_rounded, size: 56, color: AppColors.mainGreen),
          const SizedBox(height: 16),
          const Text(
            'Vos Données sont Protégées',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Nous appliquons les normes de sécurité médicale les plus strictes :',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          GlassCard(
            child: Column(
              children: [
                _buildSecurityRow(Icons.lock_outline_rounded, 'Chiffrement de bout en bout', 'Données de test chiffrées selon les standards AES-256.'),
                const Divider(height: 20),
                _buildSecurityRow(Icons.privacy_tip_outlined, 'Résultats 100% Confidentiels', 'Vos données médicales ne sont jamais partagées à des tiers.'),
                const Divider(height: 20),
                _buildSecurityRow(Icons.admin_panel_settings_outlined, 'Accès Restreint IAM', 'Accès sécurisé pour les seuls agents et médecins habilités.'),
                const Divider(height: 20),
                _buildSecurityRow(Icons.gavel_outlined, 'Conformité Réglementaire', 'Respect strict de la Loi n° 2024/017 relative à la protection des données.'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── ÉCRAN 9 — VOUS ÊTES PRÊT ! ──
  Widget _buildPage9ReadyToStart() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 16),
          ScaleTransition(
            scale: _pulseAnimation,
            child: Container(
              width: 120,
              height: 120,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.aiGradient,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.mainGreen.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipOval(
                child: Container(
                  color: Colors.white,
                  child: Image.asset('assets/images/logo.png', fit: BoxFit.contain),
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'Vous êtes prêt !',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Vous pouvez maintenant commencer votre première évaluation visuelle ou explorer votre tableau de bord.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 36),
          CaredriveButton(
            label: 'Commencer mon Examen',
            icon: Icons.play_arrow_rounded,
            onPressed: () => _finishTutorial(targetRoute: '/consentement'),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _finishTutorial(targetRoute: '/dashboard'),
              icon: const Icon(Icons.grid_view_rounded, size: 20),
              label: const Text('Découvrir le Tableau de Bord'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryNavy,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Helpers ──
  Widget _buildFeatureRow(IconData icon, String title, String desc) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primaryNavy.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primaryNavy, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                const SizedBox(height: 2),
                Text(desc, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionCard(IconData icon, String title, String desc, bool isGranted) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(icon, color: isGranted ? AppColors.mainGreen : AppColors.primaryNavy, size: 26),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                    const SizedBox(width: 8),
                    if (isGranted)
                      const Icon(Icons.check_circle, size: 16, color: AppColors.mainGreen),
                  ],
                ),
                const SizedBox(height: 2),
                Text(desc, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTourCard(IconData icon, String title, String desc, Color color) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
                const SizedBox(height: 2),
                Text(desc, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityRow(IconData icon, String title, String desc) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.mainGreen),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textMain)),
              Text(desc, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ],
          ),
        ),
      ],
    );
  }
}
