import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/guided_tour_provider.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';
import '../../../../core/widgets/interactive_app_tutorial_overlay.dart';
import '../../../../features/profile/domain/entities/user_profile.dart';
import '../../../../features/profile/presentation/providers/profile_provider.dart';
import '../../domain/entities/driver_candidate.dart';
import '../providers/test_session_provider.dart';
import '../widgets/test_selection_dialog.dart';

import '../../../../core/services/firestore_service.dart';
/// Écran d'identification et d'enregistrement du conducteur :
/// Nom complet, Date de naissance, Sexe, Numéro de téléphone,
/// Pièce d'identité (Boutons Radio Permis / CNI), Localisation actuelle, Classe de permis visée.
class DriverRegistrationScreen extends ConsumerStatefulWidget {
  const DriverRegistrationScreen({super.key});

  @override
  ConsumerState<DriverRegistrationScreen> createState() =>
      _DriverRegistrationScreenState();
}

class _DriverRegistrationScreenState
    extends ConsumerState<DriverRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _birthDateController = TextEditingController();
  final _phoneController = TextEditingController();
  final _idNumberController = TextEditingController();
  final _locationController = TextEditingController();

  String _gender = 'M';
  String _idType = 'permis'; // 'permis' ou 'cni'
  LicenseClass _licenseClass = LicenseClass.b;
  bool _hasSpectaclesCorrection = false;
  bool _isMonophtalmie = false;

  // Tutorial steps built lazily via _buildRegistrationSteps(context) for localization.

  @override
  void initState() {
    super.initState();
    _loadSavedDriverCandidate();
  }

  Future<void> _loadSavedDriverCandidate() async {
    final profileState = ref.read(userProfileProvider);
    final profile = profileState.profile;
    if (profile != null) {
      _fullNameController.text = profile.name;
      _gender = profile.gender == Gender.homme ? 'M' : 'F';
      if (profile.phone != null && profile.phone!.isNotEmpty) {
        _phoneController.text = profile.phone!;
      }
      if (profile.birthDate != null) {
        _birthDateController.text =
            '${profile.birthDate!.day.toString().padLeft(2, '0')}/'
            '${profile.birthDate!.month.toString().padLeft(2, '0')}/${profile.birthDate!.year}';
      } else if (profile.age > 0) {
        final birthYear = DateTime.now().year - profile.age;
        _birthDateController.text = '01/01/$birthYear';
      }
    }

    final uid = FirestoreService().currentUid;
    final savedCandidate = await FirestoreService().getDriverCandidate(uid);
    if (savedCandidate != null && mounted) {
      setState(() {
        if (savedCandidate.lastName.isNotEmpty) {
          _fullNameController.text = savedCandidate.lastName;
        }
        _birthDateController.text =
            '${savedCandidate.birthDate.day.toString().padLeft(2, '0')}/'
            '${savedCandidate.birthDate.month.toString().padLeft(2, '0')}/${savedCandidate.birthDate.year}';
        _gender = savedCandidate.gender;
        if (savedCandidate.phoneNumber.isNotEmpty) {
          _phoneController.text = savedCandidate.phoneNumber;
        }
        _idType = savedCandidate.drivingLicenseNumber.isNotEmpty ? 'permis' : 'cni';
        _idNumberController.text = savedCandidate.drivingLicenseNumber.isNotEmpty
            ? savedCandidate.drivingLicenseNumber
            : savedCandidate.nationalId;
        if (savedCandidate.region.isNotEmpty) {
          _locationController.text = savedCandidate.region;
        }
        _licenseClass = savedCandidate.licenseClassTargeted;
        _hasSpectaclesCorrection = savedCandidate.hasSpectaclesCorrection;
        _isMonophtalmie = savedCandidate.isMonophtalmie;
      });
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _birthDateController.dispose();
    _phoneController.dispose();
    _idNumberController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 30),
      firstDate: DateTime(now.year - 100),
      lastDate: now,
      helpText: 'Date de naissance',
    );
    if (picked != null) {
      _birthDateController.text =
          '${picked.day.toString().padLeft(2, '0')}/'
          '${picked.month.toString().padLeft(2, '0')}/${picked.year}';
    }
  }

  DateTime? _parseBirthDate(String value) {
    if (value.contains('/')) {
      final parts = value.split('/');
      if (parts.length == 3) {
        final d = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final y = int.tryParse(parts[2]);
        if (d != null && m != null && y != null) {
          try { return DateTime(y, m, d); } catch (e) {
            debugPrint('[DriverRegistrationScreen] Format date JJ/MM/AAAA invalide: $e');
          }
        }
      }
    } else if (value.contains('-')) {
      final parts = value.split('-');
      if (parts.length == 3) {
        final y = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final d = int.tryParse(parts[2]);
        if (y != null && m != null && d != null) {
          try { return DateTime(y, m, d); } catch (e) {
            debugPrint('[DriverRegistrationScreen] Format date AAAA-MM-JJ invalide: $e');
          }
        }
      }
    }
    return DateTime.tryParse(value);
  }

  void _saveAndStart() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.veuillezRemplirTousLesChampsObligatoires),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    final birthDate = _parseBirthDate(_birthDateController.text);
    if (birthDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.formatDeDateInvalideUtilisezLeFormatJj),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final idNumber = _idNumberController.text.trim();

    final candidate = DriverCandidate(
      id: _uuid(),
      nationalId: _idType == 'cni' ? idNumber : '',
      drivingLicenseNumber: _idType == 'permis' ? idNumber : '',
      firstName: '',
      lastName: _fullNameController.text.trim(),
      birthDate: birthDate,
      gender: _gender,
      phoneNumber: _phoneController.text.trim(),
      region: _locationController.text.trim(),
      licenseClassTargeted: _licenseClass,
      hasSpectaclesCorrection: _hasSpectaclesCorrection,
      isMonophtalmie: _isMonophtalmie,
    );

    final uid = FirestoreService().currentUid;
    FirestoreService().saveOrUpdateDriverCandidate(uid: uid, candidate: candidate);

    ref.read(candidateProvider.notifier).register(candidate);

    TestSelectionDialog.show(
      context,
      onSelectNormalTest: () {
        ref.read(testSessionProvider.notifier).startSession(_licenseClass);
        context.go('/test-acuite');
      },
      onSelectFatigueTest: () {
        context.go('/test-fatigue');
      },
    );
  }

  String _uuid() {
    final r = DateTime.now().microsecondsSinceEpoch;
    return '${r.toRadixString(16).padLeft(14, '0')}-'
        '${r.toRadixString(16).substring(0, 4)}-4${r.toRadixString(16).substring(4, 7)}-'
        'a${r.toRadixString(16).substring(7, 10)}-'
        '${r.toRadixString(16).substring(10)}${r.toRadixString(16).substring(10, 12)}';
  }

  @override
  Widget build(BuildContext context) {
    final tourStage = ref.watch(guidedTourProvider);
    final isTourActive = tourStage == GuidedTourStage.driverRegistration;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text(AppLocalizations.of(context)!.enregistrementDuConducteur,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => context.go('/consentement'),
            ),
          ),
          body: SafeArea(
            child: DesktopCenteredContent(
              maxWidth: 920,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 720;

                  final fullNameField = _field(
                    controller: _fullNameController,
                    label: AppLocalizations.of(context)!.nomCompletLabel,
                    hint: AppLocalizations.of(context)!.nomCompletHint,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? AppLocalizations.of(context)!.nomCompletRequis
                        : null,
                  );

                  final phoneField = _field(
                    controller: _phoneController,
                    label: AppLocalizations.of(context)!.numeroDeTelephoneLabel,
                    hint: '+237 6XX XX XX XX',
                    keyboardType: TextInputType.phone,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? AppLocalizations.of(context)!.numeroDeTelephoneRequis
                        : null,
                  );

                  final idNumberField = _field(
                    controller: _idNumberController,
                    label: _idType == 'permis'
                        ? AppLocalizations.of(context)!.nDePermisLabel
                        : AppLocalizations.of(context)!.nDeCniLabel,
                    hint: _idType == 'permis'
                        ? AppLocalizations.of(context)!.nDePermisHint
                        : AppLocalizations.of(context)!.nDeCniHint,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? (_idType == 'permis'
                            ? AppLocalizations.of(context)!.nDePermisRequis
                            : AppLocalizations.of(context)!.nDeCniRequis)
                        : null,
                  );

                  final locationField = _field(
                    controller: _locationController,
                    label: AppLocalizations.of(context)!.localisationActuelleLabel,
                    hint: AppLocalizations.of(context)!.localisationActuelleHint,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? AppLocalizations.of(context)!.localisationActuelleRequise
                        : null,
                  );

                  return Form(
                    key: _formKey,
                    child: ListView(
                      padding: EdgeInsets.symmetric(
                        horizontal: isWide ? 32 : 20,
                        vertical: isWide ? 28 : 20,
                      ),
                      children: [
                        Text(
                          AppLocalizations.of(context)!.identification,
                          style: Theme.of(context).textTheme.headlineLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppLocalizations.of(context)!.identiteEtPermisDesc,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 24),

                        if (isWide) ...[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: fullNameField),
                              const SizedBox(width: 16),
                              Expanded(child: _birthDateField(context)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(child: _genderSelector(context)),
                              const SizedBox(width: 16),
                              Expanded(child: phoneField),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _idTypeRadioSelector(context),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: idNumberField),
                              const SizedBox(width: 16),
                              Expanded(child: locationField),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _licenseClassSelector(context),
                          const SizedBox(height: 16),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: _correctionSwitch(context)),
                              const SizedBox(width: 16),
                              Expanded(child: _monophtalmieSwitch(context)),
                            ],
                          ),
                        ] else ...[
                          fullNameField,
                          const SizedBox(height: 16),
                          _birthDateField(context),
                          const SizedBox(height: 16),
                          _genderSelector(context),
                          const SizedBox(height: 16),
                          phoneField,
                          const SizedBox(height: 16),
                          _idTypeRadioSelector(context),
                          const SizedBox(height: 12),
                          idNumberField,
                          const SizedBox(height: 16),
                          locationField,
                          const SizedBox(height: 16),
                          _licenseClassSelector(context),
                          const SizedBox(height: 16),
                          _correctionSwitch(context),
                          const SizedBox(height: 8),
                          _monophtalmieSwitch(context),
                        ],
                        const SizedBox(height: 28),

                        Align(
                          alignment: isWide ? Alignment.centerRight : Alignment.center,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: isWide ? 360 : double.infinity,
                            ),
                            child: CaredriveButton(
                              label: AppLocalizations.of(context)!.demarrerLeDepistage,
                              icon: Icons.visibility,
                              onPressed: _saveAndStart,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          AppLocalizations.of(context)!
                              .champsObligatoiresDonneesChiffreesDeBoutEnBout,
                          textAlign: isWide ? TextAlign.right : TextAlign.left,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                              ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),

        if (isTourActive)
          GuidedTourOverlay(
            steps: _buildRegistrationSteps(context),
            stageLabel: 'INSCRIPTION',
            nextPageButtonLabel: AppLocalizations.of(context)!.allerALHistorique,
            onNextPage: () {
              ref.read(guidedTourProvider.notifier).goToStage(GuidedTourStage.history);
              context.go('/historique-conducteurs');
            },
            onClose: () {
              ref.read(guidedTourProvider.notifier).completeTour();
            },
          ),
      ],
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? hint,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(labelText: label, hintText: hint),
    );
  }

  Widget _birthDateField(BuildContext context) {
    return TextFormField(
      controller: _birthDateController,
      readOnly: true,
      onTap: _pickBirthDate,
      validator: (v) =>
          (v == null || v.isEmpty)
              ? AppLocalizations.of(context)!.dateDeNaissanceRequise
              : null,
      decoration: InputDecoration(
        labelText: AppLocalizations.of(context)!.dateDeNaissanceLabel,
        hintText: AppLocalizations.of(context)!.dateDeNaissanceHint,
        suffixIcon: const Icon(Icons.calendar_today, size: 18),
      ),
    );
  }

  Widget _genderSelector(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppLocalizations.of(context)!.sexe,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.onSurfaceVariant,
                )),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _genderChip(context, 'M', AppLocalizations.of(context)!.homme),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _genderChip(context, 'F', AppLocalizations.of(context)!.femme),
            ),
          ],
        ),
      ],
    );
  }

  Widget _genderChip(BuildContext context, String value, String label) {
    final selected = _gender == value;
    return InkWell(
      onTap: () => setState(() => _gender = value),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.onPrimary : AppColors.onSurface,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _idTypeRadioSelector(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context)!.typePieceIdentite,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _idTypeRadioOption(context, 'permis',
                  AppLocalizations.of(context)!.nDePermisLabel.replaceAll(' *', ''),
                  Icons.badge_outlined),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _idTypeRadioOption(context, 'cni',
                  AppLocalizations.of(context)!.nDeCniLabel.replaceAll(' *', ''),
                  Icons.credit_card_rounded),
            ),
          ],
        ),
      ],
    );
  }

  Widget _idTypeRadioOption(BuildContext context, String value, String label, IconData icon) {
    final selected = _idType == value;
    return InkWell(
      onTap: () => setState(() => _idType = value),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withValues(alpha: 0.12) : AppColors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.onSurfaceVariant,
                  width: 2,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 8),
            Icon(icon, size: 18, color: selected ? AppColors.primary : AppColors.onSurfaceVariant),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: selected ? AppColors.primary : AppColors.onSurface,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _licenseClassSelector(BuildContext context) {
    return DropdownButtonFormField<LicenseClass>(
      initialValue: _licenseClass,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: AppLocalizations.of(context)!.classeDePermisLabel,
      ),
      items: LicenseClass.values.map((lc) {
        return DropdownMenuItem(
          value: lc,
          child: Text(
            '${lc.code} — ${lc.label} (${lc.isHeavy ? AppLocalizations.of(context)!.lourd : AppLocalizations.of(context)!.leger})'),
        );
      }).toList(),
      onChanged: (v) => setState(() => _licenseClass = v ?? LicenseClass.b),
    );
  }

  Widget _correctionSwitch(BuildContext context) {
    return SwitchListTile(
      value: _hasSpectaclesCorrection,
      onChanged: (v) => setState(() => _hasSpectaclesCorrection = v),
      title: Text(AppLocalizations.of(context)!.portDeVerresCorrecteurs),
      subtitle: Text(AppLocalizations.of(context)!.cochezSiLeConducteurPorteHabituellementDesLunettes),
      contentPadding: EdgeInsets.zero,
      activeTrackColor: AppColors.primary,
    );
  }

  Widget _monophtalmieSwitch(BuildContext context) {
    return SwitchListTile(
      value: _isMonophtalmie,
      onChanged: (v) => setState(() => _isMonophtalmie = v),
      title: Text(AppLocalizations.of(context)!.ilUniqueMonophtalmie),
      subtitle: Text(AppLocalizations.of(context)!.aCouperParLAgent),
      contentPadding: EdgeInsets.zero,
      activeTrackColor: AppColors.primary,
    );
  }
  List<TutorialStepInfo> _buildRegistrationSteps(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return [
      TutorialStepInfo(
        title: l.identiteEtPermis,
        description: l.identiteEtPermisDesc,
        icon: Icons.badge_rounded,
        targetAlignment: const Alignment(0, -0.45),
        targetHeightRatio: 0.28,
      ),
      TutorialStepInfo(
        title: l.categorieDePermis,
        description: l.categorieDePermisDesc,
        icon: Icons.drive_eta_rounded,
        targetAlignment: const Alignment(0, 0.1),
        targetHeightRatio: 0.22,
      ),
      TutorialStepInfo(
        title: l.passageALHistorique,
        description: l.passageALHistoriqueDesc,
        icon: Icons.history_rounded,
        targetAlignment: const Alignment(0, 0.55),
        targetHeightRatio: 0.22,
      ),
    ];
  }
}
