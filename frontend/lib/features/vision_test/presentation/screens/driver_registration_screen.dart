import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/guided_tour_provider.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/widgets/interactive_app_tutorial_overlay.dart';
import '../../../../core/widgets/page_tutorial_overlay.dart';
import '../../../../features/profile/domain/entities/user_profile.dart';
import '../../../../features/profile/presentation/providers/profile_provider.dart';
import '../../domain/entities/driver_candidate.dart';
import '../providers/test_session_provider.dart';

/// Écran d'identification et d'enregistrement du conducteur (cf. parcours
/// utilisateur §1.4) : Noms, Prénoms, Âge, Téléphone, Sexe, N° de permis,
/// Région, CNI et classe de permis visée.
class DriverRegistrationScreen extends ConsumerStatefulWidget {
  const DriverRegistrationScreen({super.key});

  @override
  ConsumerState<DriverRegistrationScreen> createState() =>
      _DriverRegistrationScreenState();
}

class _DriverRegistrationScreenState
    extends ConsumerState<DriverRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nationalIdController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _birthDateController = TextEditingController();
  final _phoneController = TextEditingController();
  final _licenseNumberController = TextEditingController();

  String _gender = 'M';
  LicenseClass _licenseClass = LicenseClass.b;
  bool _hasSpectaclesCorrection = false;
  bool _isMonophtalmie = false;
  String? _region;

  static const _regions = [
    'Adamaoua', 'Centre', 'Est', 'Extrême-Nord', 'Littoral', 'Nord',
    'Nord-Ouest', 'Ouest', 'Sud', 'Sud-Ouest',
  ];

  @override
  void initState() {
    super.initState();
    final profile = ref.read(userProfileProvider);
    if (profile != null) {
      _fullNameController.text = profile.name;
      _gender = profile.gender == Gender.homme ? 'M' : 'F';
      if (profile.phone != null && profile.phone!.isNotEmpty) {
        _phoneController.text = profile.phone!;
      }
      if (profile.age > 0) {
        final birthYear = DateTime.now().year - profile.age;
        _birthDateController.text = '01/01/$birthYear';
      }
    }
  }

  @override
  void dispose() {
    _nationalIdController.dispose();
    _fullNameController.dispose();
    _birthDateController.dispose();
    _phoneController.dispose();
    _licenseNumberController.dispose();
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
        const SnackBar(
          content: Text('Veuillez remplir tous les champs obligatoires (*)'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    final birthDate = _parseBirthDate(_birthDateController.text);
    if (birthDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Format de date invalide. Utilisez le format JJ/MM/AAAA'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final candidate = DriverCandidate(
      id: _uuid(),
      nationalId: _nationalIdController.text.trim(),
      firstName: '',
      lastName: _fullNameController.text.trim(),
      birthDate: birthDate,
      gender: _gender,
      phoneNumber: _phoneController.text.trim(),
      region: _region ?? '',
      drivingLicenseNumber: _licenseNumberController.text.trim(),
      licenseClassTargeted: _licenseClass,
      hasSpectaclesCorrection: _hasSpectaclesCorrection,
      isMonophtalmie: _isMonophtalmie,
    );

    ref.read(candidateProvider.notifier).register(candidate);
    ref.read(testSessionProvider.notifier).startSession(_licenseClass);
    context.go('/test-acuite');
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
    final tourState = ref.watch(guidedTourProvider);
    final isTourActive = tourState.isActive && tourState.stage == TourStage.registration;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Enregistrement du conducteur',
                style: TextStyle(fontWeight: FontWeight.bold)),
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => context.go('/consentement'),
            ),
          ),
          body: SafeArea(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Identification',
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ces informations servent à établir le certificat d\'aptitude '
                    'visuelle conforme à l\'Arrêté N° 001/MINT/MINSANTE.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 24),
                  _field(
                    controller: _nationalIdController,
                    label: 'Numéro de la CNI *',
                    hint: 'Ex : 104567890',
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'CNI requise' : null,
                  ),
                  const SizedBox(height: 16),
                  _field(
                    controller: _fullNameController,
                    label: 'Nom complet *',
                    hint: 'Noms et prénoms',
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Nom complet requis' : null,
                  ),
                  const SizedBox(height: 16),
                  _birthDateField(context),
                  const SizedBox(height: 16),
                  _genderSelector(context),
                  const SizedBox(height: 16),
                  _field(
                    controller: _phoneController,
                    label: 'Numéro de téléphone',
                    hint: '+237 6XX XX XX XX',
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 16),
                  _field(
                    controller: _licenseNumberController,
                    label: 'N° de permis de conduire',
                    hint: 'Ex : CB-2024-XXXX',
                  ),
                  const SizedBox(height: 16),
                  _regionSelector(context),
                  const SizedBox(height: 16),
                  _licenseClassSelector(context),
                  const SizedBox(height: 16),
                  _correctionSwitch(context),
                  const SizedBox(height: 8),
                  _monophtalmieSwitch(context),
                  const SizedBox(height: 24),
                  CaredriveButton(
                    label: 'Démarrer le dépistage',
                    icon: Icons.visibility,
                    onPressed: _saveAndStart,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '* Champs obligatoires. Données chiffrées de bout en bout (AES-256).',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                        ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),

        if (isTourActive)
          PageTutorialOverlay(
            pageTitle: 'Tutoriel — Inscription',
            steps: const [
              TutorialStepInfo(
                title: 'Identité & CNI Conducteur',
                description:
                    'Indiquez le N° CNI et le Nom complet du conducteur pour rattacher le rapport médical.',
                icon: Icons.badge_rounded,
                targetAlignment: Alignment(0, -0.45),
                targetHeightRatio: 0.28,
              ),
              TutorialStepInfo(
                title: 'Catégorie de Permis Visée',
                description:
                    'Sélectionnez la catégorie de permis (Permis B Léger ou Permis Lourd A/C/D) pour ajuster les normes visuelles.',
                icon: Icons.drive_eta_rounded,
                targetAlignment: Alignment(0, 0.1),
                targetHeightRatio: 0.22,
              ),
              TutorialStepInfo(
                title: 'Correcteurs & Monophtalmie',
                description:
                    'Indiquez le port de verres correcteurs ou si le test concerne un œil unique.',
                icon: Icons.visibility_rounded,
                targetAlignment: Alignment(0, 0.55),
                targetHeightRatio: 0.22,
              ),
            ],
            onComplete: () {
              ref.read(testSessionProvider.notifier).startSession(_licenseClass);
              ref.read(guidedTourProvider.notifier).advanceFromRegistration(context);
            },
            onSkipAll: () {
              ref.read(guidedTourProvider.notifier).stopTour();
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
          (v == null || v.isEmpty) ? 'Date de naissance requise' : null,
      decoration: const InputDecoration(
        labelText: 'Date de naissance *',
        hintText: 'JJ/MM/AAAA',
        suffixIcon: Icon(Icons.calendar_today, size: 18),
      ),
    );
  }

  Widget _genderSelector(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Sexe',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.onSurfaceVariant,
                )),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _genderChip(context, 'M', 'Masculin'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _genderChip(context, 'F', 'Féminin'),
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

  Widget _regionSelector(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: _region,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Région *',
        hintText: 'Sélectionnez votre région',
      ),
      items: _regions
          .map((r) => DropdownMenuItem(value: r, child: Text(r)))
          .toList(),
      onChanged: (v) => setState(() => _region = v),
      validator: (v) => (v == null || v.isEmpty) ? 'Région requise' : null,
    );
  }

  Widget _licenseClassSelector(BuildContext context) {
    return DropdownButtonFormField<LicenseClass>(
      initialValue: _licenseClass,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Classe de permis visée *',
      ),
      items: LicenseClass.values.map((lc) {
        return DropdownMenuItem(
          value: lc,
          child: Text('${lc.code} — ${lc.label}'
              ' (${lc.isHeavy ? 'Lourd' : 'Léger'})'),
        );
      }).toList(),
      onChanged: (v) => setState(() => _licenseClass = v ?? LicenseClass.b),
    );
  }

  Widget _correctionSwitch(BuildContext context) {
    return SwitchListTile(
      value: _hasSpectaclesCorrection,
      onChanged: (v) => setState(() => _hasSpectaclesCorrection = v),
      title: const Text('Port de verres correcteurs'),
      subtitle: const Text(
          'Cochez si le conducteur porte habituellement des lunettes ou lentilles'),
      contentPadding: EdgeInsets.zero,
      activeTrackColor: AppColors.primary,
    );
  }

  Widget _monophtalmieSwitch(BuildContext context) {
    return SwitchListTile(
      value: _isMonophtalmie,
      onChanged: (v) => setState(() => _isMonophtalmie = v),
      title: const Text('Œil unique (monophtalmie)'),
      subtitle: const Text(
          'À cocher par l\'agent. Le barème impose alors > 6/10 (léger) ou '
          '≥ 8/10 (lourd) sur l\'œil unique'),
      contentPadding: EdgeInsets.zero,
      activeTrackColor: AppColors.primary,
    );
  }
}
