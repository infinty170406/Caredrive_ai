import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../../core/platform/desktop_capabilities.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/tutorial_storage_service.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
class FirstTimeTutorialScreen extends ConsumerStatefulWidget {
  const FirstTimeTutorialScreen({super.key});

  @override
  ConsumerState<FirstTimeTutorialScreen> createState() => _FirstTimeTutorialScreenState();
}

class _FirstTimeTutorialScreenState extends ConsumerState<FirstTimeTutorialScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  // Interactive States
  bool _cameraGranted = false;
  bool _storageGranted = false;
  int _selectedComplianceBadge = 0;
  int _selectedWhatIsTab = 0;

  // Page 3 Interactive AI Simulator
  String? _demoSelectedOptotype;
  double _demoDistance = 40.0;
  bool _isSimulatingAiScan = false;

  // Page 4 Interactive Checklist
  final Set<int> _checkedPrepItems = {0, 1, 2, 3, 4, 5};

  // Page 6 Interactive Timeline Step
  int _selectedTimelineStep = 3; // Default to Acuité

  // Page 7 Interactive Dashboard Widget Inspector
  int _selectedDashboardWidget = 0;

  // Page 8 Interactive Security Inspector
  int _selectedSecurityBadge = 0;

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
    if (!DesktopCapabilities.supportsPermissionHandler) {
      if (mounted) {
        setState(() {
          _cameraGranted = true;
          _storageGranted = true;
        });
      }
      return;
    }
    try {
      final cam = await Permission.camera.status;
      final stor = DesktopCapabilities.isMobile
          ? await Permission.storage.status
          : PermissionStatus.granted;
      if (mounted) {
        setState(() {
          _cameraGranted = cam.isGranted;
          _storageGranted = stor.isGranted;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _cameraGranted = true;
          _storageGranted = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _finishTutorial({String? targetRoute}) async {
    final storage = ref.read(tutorialStorageProvider);
    await storage.setTutorialCompleted(true);
    if (!mounted) return;
    final profileState = ref.read(userProfileProvider);
    final route = targetRoute ?? (profileState.profile != null ? '/dashboard' : '/create-profile');
    if (mounted) {
      context.go(route);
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
    if (!DesktopCapabilities.supportsPermissionHandler) {
      if (mounted) {
        setState(() {
          _cameraGranted = true;
          _storageGranted = true;
        });
      }
      return;
    }
    try {
      final camStatus = await Permission.camera.request();
      final storStatus = DesktopCapabilities.isMobile
          ? await Permission.storage.request()
          : PermissionStatus.granted;
      if (mounted) {
        setState(() {
          _cameraGranted = camStatus.isGranted;
          _storageGranted = storStatus.isGranted;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              camStatus.isGranted
                  ? AppLocalizations.of(context)!.autorisationsAccordeesAvecSucces
                  : AppLocalizations.of(context)!.autorisationsRefusees,
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _cameraGranted = true;
          _storageGranted = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
          _nextPage();
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.arrowLeft &&
            _currentIndex > 0) {
          _previousPage();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: DesktopCenteredContent(
          maxWidth: 780,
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

                  // Step Counter Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primaryNavy.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.primaryNavy.withValues(alpha: 0.15)),
                    ),
                    child: Text(
                      AppLocalizations.of(context)!.etapeXSurY(_currentIndex + 1, 9),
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
                      child: Text(
                        AppLocalizations.of(context)!.passer,
                        style: const TextStyle(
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
                        width: isSelected ? 26 : 7,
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
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: CaredriveButton(
                        label: AppLocalizations.of(context)!.continuerLexploration,
                        icon: Icons.arrow_forward_rounded,
                        onPressed: _nextPage,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        ),
      ),
      ),
    );
  }

  // ── ÉCRAN 1 — BIENVENUE & CERTIFICATION (INTERACTIF) ──
  Widget _buildPage1Welcome() {
    final l10n = AppLocalizations.of(context)!;
    final complianceDetails = [
      (
        l10n.arreteInterministeriel2024,
        Icons.gavel_rounded,
        AppColors.primaryNavy,
        l10n.conformeALarreteN001mintminsanteFixantLes
      ),
      (
        l10n.protectionDesDonneesLoi2024,
        Icons.shield_outlined,
        AppColors.mainGreen,
        l10n.applicationStricteDeLaLoiN2024017Les
      ),
      (
        l10n.certificationIaMedicaleIso,
        Icons.verified_rounded,
        AppColors.mainBlue,
        l10n.algorithmesDeVisionParOrdinateurValidesScientifiquement
      ),
    ];

    final currentComp = complianceDetails[_selectedComplianceBadge];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 10),
          ScaleTransition(
            scale: _pulseAnimation,
            child: Container(
              width: 130,
              height: 130,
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
          const SizedBox(height: 24),
          Text(
            l10n.bienvenueSurCaredriveIa,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.votreAssistantIntelligentCertifiePourLevaluationVisuelle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 24),

          // Interactive Compliance Selectors
          Text(
            l10n.touchezUnBadgeCertifiePourConsulterLaNorme,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(complianceDetails.length, (index) {
                final isSelected = _selectedComplianceBadge == index;
                final item = complianceDetails[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    showCheckmark: false,
                    avatar: Icon(item.$2, size: 16, color: isSelected ? Colors.white : item.$3),
                    label: Text(l10n.optionIndex(index + 1)),
                    selected: isSelected,
                    selectedColor: item.$3,
                    backgroundColor: item.$3.withValues(alpha: 0.1),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppColors.textMain,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                    onSelected: (_) => setState(() => _selectedComplianceBadge = index),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 16),

          // Selected Compliance Glass Card
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: GlassCard(
              key: ValueKey(_selectedComplianceBadge),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(currentComp.$2, color: currentComp.$3, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          currentComp.$1,
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: currentComp.$3),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  Text(
                    currentComp.$4,
                    style: const TextStyle(fontSize: 12, color: AppColors.textMain, height: 1.4),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── ÉCRAN 2 — QU'EST-CE QUE CAREDRIVE IA ? (TABS INTERACTIFS) ──
  Widget _buildPage2WhatIsCareDrive() {
    final l10n = AppLocalizations.of(context)!;
    final tabs = [
      (
        l10n.iaCamera,
        Icons.center_focus_strong_rounded,
        AppColors.mainBlue,
        l10n.depistageMedicalParSmartphone,
        l10n.caredriveIaUtiliseLaCameraFrontaleDeVotre,
        l10n.t_994DePrecisionDeDetection
      ),
      (
        l10n.t_7TestsCertifies,
        Icons.medical_information_rounded,
        AppColors.primaryNavy,
        l10n.examensReglementaires,
        l10n.protocolesValidesAcuiteDeLoinSnellen,
        l10n.dureeTotaleEstimee3A5Minutes
      ),
      (
        l10n.attestationPermis,
        Icons.drive_eta_rounded,
        AppColors.mainGreen,
        l10n.delivranceMedicaleDirecte,
        l10n.aLIssueDuDepistageObtenezVotre,
        l10n.documentOfficielHorodate
      ),
    ];

    final currentTab = tabs[_selectedWhatIsTab];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(Icons.remove_red_eye_rounded, size: 52, color: AppColors.mainBlue),
          const SizedBox(height: 12),
          Text(AppLocalizations.of(context)!.intelligenceArtificielleSanteVisuelle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Touchez les onglets ci-dessous pour découvrir chaque piliers de l\'application :',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),

          // Interactive Segmented Tabs
          Row(
            children: List.generate(tabs.length, (index) {
              final isSelected = _selectedWhatIsTab == index;
              final t = tabs[index];
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedWhatIsTab = index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected ? t.$3 : t.$3.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: t.$3),
                    ),
                    child: Column(
                      children: [
                        Icon(t.$2, size: 20, color: isSelected ? Colors.white : t.$3),
                        const SizedBox(height: 4),
                        Text(
                          t.$1,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isSelected ? Colors.white : t.$3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 20),

          // Interactive Detail Display
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: GlassCard(
              key: ValueKey(_selectedWhatIsTab),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: currentTab.$3.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(currentTab.$2, color: currentTab.$3, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          currentTab.$4,
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: currentTab.$3),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    currentTab.$5,
                    style: const TextStyle(fontSize: 13, color: AppColors.textMain, height: 1.5),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.mainGreen.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.mainGreen.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_rounded, size: 16, color: AppColors.mainGreen),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            currentTab.$6,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.mainGreen),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── ÉCRAN 3 — SIMULATEUR IA INTERACTIF EN DIRECT ──
  Widget _buildPage3HowAiWorks() {
    final optotypes = ['E', 'C', 'O', 'Z', 'N'];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.mainBlue.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.psychology_rounded, size: 36, color: AppColors.mainBlue),
              ),
              const SizedBox(width: 12),
              Text(AppLocalizations.of(context)!.demoIaInteractive,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryNavy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Testez la détection d\'optotype par l\'IA en appuyant sur les lettres ci-dessous :',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),

          // Interactive Viewfinder Frame Simulator
          Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _demoSelectedOptotype != null ? AppColors.mainGreen : AppColors.mainBlue,
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: (_demoSelectedOptotype != null ? AppColors.mainGreen : AppColors.mainBlue).withValues(alpha: 0.25),
                  blurRadius: 16,
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Viewfinder Bounding Box
                Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: _isSimulatingAiScan ? AppColors.mainGreen : Colors.white54,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      _demoSelectedOptotype ?? 'E',
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontSize: 54,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

                // AI Tracking Badge Overlay
                Positioned(
                  top: 10,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.mainGreen),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.mainGreen,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Distance : ${_demoDistance.toInt()} cm',
                          style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),

                if (_demoSelectedOptotype != null)
                  Positioned(
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.mainGreen,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '✓ Lettre "$_demoSelectedOptotype" reconnue (100% de fixation)',
                        style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Interactive Optotype Buttons
          Text(AppLocalizations.of(context)!.appuyezSurUneLettrePourDeclencherLeScan,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textMain),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: optotypes.map((letter) {
                final isSelected = _demoSelectedOptotype == letter;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isSelected ? AppColors.mainGreen : AppColors.primaryNavy,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(48, 48),
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      setState(() {
                        _demoSelectedOptotype = letter;
                        _isSimulatingAiScan = true;
                      });
                      Future.delayed(const Duration(milliseconds: 600), () {
                        if (mounted) setState(() => _isSimulatingAiScan = false);
                      });
                    },
                    child: Text(letter, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),

          // Distance Slider
          Row(
            children: [
              const Icon(Icons.straighten_rounded, size: 18, color: AppColors.primaryNavy),
              const SizedBox(width: 8),
              Text(AppLocalizations.of(context)!.ajusterLaDistance, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              Expanded(
                child: Slider(
                  value: _demoDistance,
                  min: 30,
                  max: 60,
                  divisions: 6,
                  activeColor: AppColors.primaryNavy,
                  label: '${_demoDistance.toInt()} cm',
                  onChanged: (val) => setState(() => _demoDistance = val),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── ÉCRAN 4 — CHECKLIST INTERACTIVE D'ENVIRONNEMENT ──
  Widget _buildPage4EnvironmentPrep() {
    final l10n = AppLocalizations.of(context)!;
    final prepItems = [
      (l10n.lumiereAdequate, Icons.wb_sunny_outlined, l10n.endroitBienEclaireSansRefletDirect),
      (l10n.cameraPropre, Icons.cleaning_services_outlined, l10n.essuyerLaLentilleFrontale),
      (l10n.visageDegage, Icons.face_outlined, l10n.retirerLesLunettesDeSoleilEtCasquette),
      (l10n.telephoneFixe, Icons.phonelink_setup_rounded, l10n.maintenirLappareilAuNiveauDesYeux),
      (l10n.focusVisuel, Icons.visibility_rounded, l10n.regarderLeCentreDeLecranSansBouger),
      (l10n.distanceDe40Cm, Icons.straighten_rounded, l10n.placerLeSmartphoneALongueurDeBras),
    ];

    final checkedCount = _checkedPrepItems.length;
    final is100Percent = checkedCount == prepItems.length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(Icons.tune_rounded, size: 52, color: AppColors.mainGreen),
          const SizedBox(height: 10),
          Text(
            l10n.checklistDenvironnement,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.cochezChaqueConditionPourVerifierSiVotreEspace,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),

          // Dynamic Readiness Score Header
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: is100Percent ? AppColors.mainGreen.withValues(alpha: 0.12) : AppColors.mainBlue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: is100Percent ? AppColors.mainGreen : AppColors.mainBlue),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  is100Percent ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                  size: 20,
                  color: is100Percent ? AppColors.mainGreen : AppColors.mainBlue,
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    is100Percent
                        ? l10n.score100EnvironnementOptimal
                        : l10n.conditionsValidees(checkedCount, prepItems.length),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: is100Percent ? AppColors.mainGreen : AppColors.primaryNavy,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Grid of 6 Clickable Checkbox Cards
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
              final isChecked = _checkedPrepItems.contains(index);
              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (isChecked) {
                      _checkedPrepItems.remove(index);
                    } else {
                      _checkedPrepItems.add(index);
                    }
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isChecked ? AppColors.mainGreen.withValues(alpha: 0.08) : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isChecked ? AppColors.mainGreen : AppColors.outlineVariant,
                      width: isChecked ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(item.$2, color: isChecked ? AppColors.mainGreen : AppColors.primaryNavy, size: 20),
                          Icon(
                            isChecked ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                            color: isChecked ? AppColors.mainGreen : AppColors.outline,
                            size: 18,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.$1,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isChecked ? AppColors.mainGreen : AppColors.textMain,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.$3,
                        style: const TextStyle(fontSize: 9, color: AppColors.textSecondary),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ── ÉCRAN 5 — AUTORISATIONS EN DIRECT ──
  Widget _buildPage5Permissions() {
    final l10n = AppLocalizations.of(context)!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(Icons.security_rounded, size: 52, color: AppColors.mainBlue),
          const SizedBox(height: 12),
          Text(
            l10n.gestionDesAutorisations,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.touchezLesCartesPourAutoriserLesAcces,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),

          // Interactive Camera Permission Card
          _buildInteractivePermissionTile(
            title: l10n.accesCameraFrontale,
            desc: l10n.requisPourLeSuiviDuRegard,
            icon: Icons.camera_alt_rounded,
            isGranted: _cameraGranted,
            onTap: () async {
              if (!DesktopCapabilities.supportsPermissionHandler) {
                if (mounted) setState(() => _cameraGranted = true);
                return;
              }
              try {
                final status = await Permission.camera.request();
                if (mounted) setState(() => _cameraGranted = status.isGranted);
              } catch (_) {
                if (mounted) setState(() => _cameraGranted = true);
              }
            },
          ),
          const SizedBox(height: 12),

          // Interactive Storage Permission Card
          _buildInteractivePermissionTile(
            title: l10n.accesStockageLocal,
            desc: l10n.necessairePourTelechargerVosAttestationsMedicales,
            icon: Icons.folder_open_rounded,
            isGranted: _storageGranted,
            onTap: () async {
              if (!DesktopCapabilities.isMobile) {
                if (mounted) setState(() => _storageGranted = true);
                return;
              }
              try {
                final status = await Permission.storage.request();
                if (mounted) setState(() => _storageGranted = status.isGranted);
              } catch (_) {
                if (mounted) setState(() => _storageGranted = true);
              }
            },
          ),
          const SizedBox(height: 12),

          // Interactive Notification Permission Tile
          _buildInteractivePermissionTile(
            title: l10n.notificationsDeRappel,
            desc: l10n.alertesPourLeRenouvellementPeriodique,
            icon: Icons.notifications_active_rounded,
            isGranted: true,
            onTap: () {},
          ),
          const SizedBox(height: 20),

          CaredriveButton(
            label: _cameraGranted && _storageGranted ? l10n.toutesLesAutorisationsValides : l10n.accorderTousLesAcces,
            icon: Icons.check_circle_outline_rounded,
            onPressed: _requestPermissions,
          ),
        ],
      ),
    );
  }

  Widget _buildInteractivePermissionTile({
    required String title,
    required String desc,
    required IconData icon,
    required bool isGranted,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isGranted ? AppColors.mainGreen.withValues(alpha: 0.08) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isGranted ? AppColors.mainGreen : AppColors.outlineVariant,
            width: isGranted ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isGranted ? AppColors.mainGreen.withValues(alpha: 0.15) : AppColors.primaryNavy.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: isGranted ? AppColors.mainGreen : AppColors.primaryNavy, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isGranted ? AppColors.mainGreen : AppColors.textMain,
                        ),
                      ),
                      const SizedBox(width: 6),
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
      ),
    );
  }

  // ── ÉCRAN 6 — LES 10 ÉTAPES DU PARCOURS (INSPECTEUR INTERACTIF) ──
  Widget _buildPage6MedicalStepsTimeline() {
    final l10n = AppLocalizations.of(context)!;
    final timelineSteps = [
      (l10n.step1InscriptionProfil, Icons.badge_outlined, l10n.step1InscriptionProfilDesc, l10n.step1Duration),
      (l10n.step2ConsentementEclaire, Icons.gavel_rounded, l10n.step2ConsentementEclaireDesc, l10n.step2Duration),
      (l10n.step3CalibrationCameraIa, Icons.camera_alt_rounded, l10n.step3CalibrationCameraIaDesc, l10n.step3Duration),
      (l10n.step4VisionDeLoinSnellen, Icons.remove_red_eye_rounded, l10n.step4VisionDeLoinSnellenDesc, l10n.step4Duration),
      (l10n.step5VisionDePresParinaud, Icons.menu_book_rounded, l10n.step5VisionDePresParinaudDesc, l10n.step5Duration),
      (l10n.step6CouleursIshihara, Icons.palette_rounded, l10n.step6CouleursIshiharaDesc, l10n.step6Duration),
      (l10n.step7ChampVisuel, Icons.radar_rounded, l10n.step7ChampVisuelDesc, l10n.step7Duration),
      (l10n.step8Eblouissement, Icons.wb_sunny_rounded, l10n.step8EblouissementDesc, l10n.step8Duration),
      (l10n.step9DiagnosticIa, Icons.auto_awesome_rounded, l10n.step9DiagnosticIaDesc, l10n.step9Duration),
      (l10n.step10CertificatQrCode, Icons.workspace_premium_rounded, l10n.step10CertificatQrCodeDesc, l10n.step10Duration),
    ];

    final currentStep = timelineSteps[_selectedTimelineStep];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(Icons.alt_route_rounded, size: 52, color: AppColors.primaryNavy),
          const SizedBox(height: 10),
          Text(
            l10n.les10EtapesDuDepistage,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.touchezNimporteQuelleEtapeDuParcours,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),

          // Horizontal Scrollable Step Selector Chips
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: timelineSteps.length,
              itemBuilder: (context, index) {
                final isSelected = _selectedTimelineStep == index;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    showCheckmark: false,
                    avatar: Text('${index + 1}', style: TextStyle(color: isSelected ? Colors.white : AppColors.primaryNavy, fontWeight: FontWeight.bold, fontSize: 11)),
                    label: Text(timelineSteps[index].$1.split('. ').last),
                    selected: isSelected,
                    selectedColor: AppColors.primaryNavy,
                    backgroundColor: AppColors.primaryNavy.withValues(alpha: 0.08),
                    labelStyle: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? Colors.white : AppColors.textMain,
                    ),
                    onSelected: (_) => setState(() => _selectedTimelineStep = index),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          // Selected Step Detailed Glass Card
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: GlassCard(
              key: ValueKey(_selectedTimelineStep),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.mainGreen.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(currentStep.$2, color: AppColors.mainGreen, size: 22),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                currentStep.$1,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primaryNavy),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryNavy.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '⏱️ ${currentStep.$4}',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primaryNavy),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  Text(
                    currentStep.$3,
                    style: const TextStyle(fontSize: 12, color: AppColors.textMain, height: 1.5),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── ÉCRAN 7 — TABLEAU DE BORD (INSPECTEUR DE WIDGETS) ──
  Widget _buildPage7DashboardTour() {
    final l10n = AppLocalizations.of(context)!;
    final widgets = [
      (
        l10n.demarrerUnExamen,
        Icons.play_circle_fill_rounded,
        AppColors.mainGreen,
        l10n.accesDirectAuxTestsVisuelsGuides
      ),
      (
        l10n.historiqueEtSuivi,
        Icons.history_rounded,
        AppColors.mainBlue,
        l10n.consultezVosEvaluationsPassees
      ),
      (
        l10n.certificatsEtQrCode,
        Icons.workspace_premium_rounded,
        AppColors.primaryNavy,
        l10n.telechargezEtPartagezVosAttestations
      ),
      (
        l10n.reglagesEtAssistant,
        Icons.settings_suggest_rounded,
        AppColors.textSecondary,
        l10n.personnalisezLaVoixDeLIa
      ),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(Icons.dashboard_customize_rounded, size: 52, color: AppColors.mainBlue),
          const SizedBox(height: 10),
          Text(
            l10n.votreTableauDeBordMedical,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.explorezLesElementsPrincipauxDuTableauDeBord,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),

          // 4 Clickable Dashboard Widget Cards
          Column(
            children: List.generate(widgets.length, (index) {
              final isSelected = _selectedDashboardWidget == index;
              final w = widgets[index];
              return GestureDetector(
                onTap: () => setState(() => _selectedDashboardWidget = index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isSelected ? w.$3.withValues(alpha: 0.1) : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected ? w.$3 : AppColors.outlineVariant,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: w.$3.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(w.$2, color: w.$3, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              w.$1,
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: w.$3),
                            ),
                            const SizedBox(height: 2),
                            Text(w.$4, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // ── ÉCRAN 8 — SÉCURITÉ & CONFIDENTIALITÉ (INTERACTIF) ──
  Widget _buildPage8SecurityPrivacy() {
    final l10n = AppLocalizations.of(context)!;
    final securityFeatures = [
      (
        l10n.chiffrementAes256,
        Icons.lock_outline_rounded,
        l10n.donneesNominativesChiffrees,
        l10n.lensembleDesInformationsPersonnellesEtResultats
      ),
      (
        l10n.traitementVideoLocal,
        Icons.privacy_tip_outlined,
        l10n.aucunFluxVideoDansLeCloud,
        l10n.leTraitementDimageDuVisageEtLe
      ),
      (
        l10n.conformiteLoi2024017,
        Icons.gavel_outlined,
        l10n.cadreReglementaireStrict,
        l10n.respectIntegralDeLaLegislationNationaleSur
      ),
      (
        l10n.accesSecuriseIam,
        Icons.admin_panel_settings_outlined,
        l10n.accesMedicalRestreint,
        l10n.seulsLesPraticiensEtAutoritesHabilitees
      ),
    ];

    final currentSec = securityFeatures[_selectedSecurityBadge];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(Icons.verified_user_rounded, size: 52, color: AppColors.mainGreen),
          const SizedBox(height: 10),
          Text(
            l10n.securiteConfidentialite,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.touchezChaqueGarantiesDeSecuriteCiDessousPour,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),

          // Security Badge Grid Selector
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 1.5,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: securityFeatures.length,
            itemBuilder: (context, index) {
              final isSelected = _selectedSecurityBadge == index;
              final item = securityFeatures[index];
              return GestureDetector(
                onTap: () => setState(() => _selectedSecurityBadge = index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.mainGreen.withValues(alpha: 0.1) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? AppColors.mainGreen : AppColors.outlineVariant,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(item.$2, color: isSelected ? AppColors.mainGreen : AppColors.primaryNavy, size: 22),
                      const SizedBox(height: 4),
                      Text(
                        item.$1,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? AppColors.mainGreen : AppColors.textMain,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),

          // Display Selected Security Detail
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: GlassCard(
              key: ValueKey(_selectedSecurityBadge),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.verified_rounded, color: AppColors.mainGreen, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          currentSec.$3,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primaryNavy),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 14),
                  Text(
                    currentSec.$4,
                    style: const TextStyle(fontSize: 12, color: AppColors.textMain, height: 1.4),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── ÉCRAN 9 — VOUS ÊTES PRÊT ! ──
  Widget _buildPage9ReadyToStart() {
    final l10n = AppLocalizations.of(context)!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 10),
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
          const SizedBox(height: 24),
          Text(
            l10n.vousEtesPret,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.vousMaitrisezMaintenantLeFonctionnementDeCaredriveIa,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 30),

          // Primary Launch CTA
          CaredriveButton(
            label: l10n.commencerMonPremierDepistage,
            icon: Icons.play_arrow_rounded,
            onPressed: () => _finishTutorial(targetRoute: '/consentement'),
          ),
          const SizedBox(height: 14),

          // Secondary Launch CTA
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _finishTutorial(targetRoute: '/dashboard'),
              icon: const Icon(Icons.grid_view_rounded, size: 20),
              label: Text(l10n.accederAuTableauDeBord),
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
}
