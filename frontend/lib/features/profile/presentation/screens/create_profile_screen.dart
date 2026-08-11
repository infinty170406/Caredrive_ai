import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../providers/profile_provider.dart';

class CreateProfileScreen extends ConsumerStatefulWidget {
  const CreateProfileScreen({super.key});

  @override
  ConsumerState<CreateProfileScreen> createState() => _CreateProfileScreenState();
}

class _CreateProfileScreenState extends ConsumerState<CreateProfileScreen> {
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _picker = ImagePicker();
  File? _photoFile;
  Gender? _selectedGender;
  Profession? _selectedProfession;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(userProfileProvider);
    if (profile != null) {
      _nameController.text = profile.name;
      _ageController.text = profile.age > 0 ? '${profile.age}' : '';
      _selectedGender = profile.gender;
      _selectedProfession = profile.profession;
      if (profile.photoUrl != null && File(profile.photoUrl!).existsSync()) {
        _photoFile = File(profile.photoUrl!);
      }
    }
  }

  Future<void> _pickPhoto() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (picked != null && mounted) {
      setState(() => _photoFile = File(picked.path));
    }
  }

  void _saveAndContinue() {
    if (_nameController.text.isEmpty || _selectedGender == null || _selectedProfession == null) return;

    final profile = UserProfile(
      name: _nameController.text,
      age: int.tryParse(_ageController.text) ?? 0,
      gender: _selectedGender!,
      profession: _selectedProfession!,
      photoUrl: _photoFile?.path,
    );

    ref.read(userProfileProvider.notifier).setProfile(profile);
    context.go('/dashboard');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final initials = _nameController.text.isNotEmpty
        ? _nameController.text
            .split(' ')
            .map((e) => e.isNotEmpty ? e[0].toUpperCase() : '')
            .take(2)
            .join()
        : 'CD';

    return Scaffold(
      appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.go('/onboarding'),
          ),
        title: const Text(
          'Création de profil',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w500,
            color: AppColors.onSurface,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              const SizedBox(height: 24),
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  color: AppColors.primaryFixed,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surface, width: 2),
                ),
                clipBehavior: Clip.antiAlias,
                child: _photoFile != null
                    ? Image.file(_photoFile!, fit: BoxFit.cover)
                    : Center(
                        child: Text(
                          initials,
                          style: Theme.of(context).textTheme.displayLarge?.copyWith(
                            color: AppColors.onPrimaryFixed,
                            fontSize: 36,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _pickPhoto,
                icon: const Icon(Icons.add_a_photo, size: 20),
                label: Text(_photoFile != null ? 'Changer la photo' : 'Ajouter une photo'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  backgroundColor: AppColors.surfaceContainerLow,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9999),
                  ),
                ),
              ),
              const SizedBox(height: 40),
              _buildInputField(label: 'Nom complet', controller: _nameController, hint: 'Saisissez votre nom'),
              const SizedBox(height: 24),
              _buildInputField(label: 'Âge', controller: _ageController, hint: 'Ex: 45', keyboardType: TextInputType.number),
              const SizedBox(height: 24),
              _buildGenderSelector(),
              const SizedBox(height: 24),
              _buildProfessionSelector(),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.auto_awesome, color: AppColors.primary, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Optimisation IA', style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontSize: 16, fontWeight: FontWeight.w500,
                          )),
                          const SizedBox(height: 4),
                          Text(
                            'CareDrive adapte automatiquement la sensibilité des tests visuels en fonction de votre âge pour garantir des résultats précis et équitables.',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Divider(color: AppColors.outlineVariant),
              const SizedBox(height: 16),
              CaredriveButton(
                label: 'Continuer',
                icon: Icons.arrow_forward,
                variant: ButtonVariant.rounded,
                onPressed: _saveAndContinue,
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputField({
    required String label,
    required TextEditingController controller,
    String? hint,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0.5, color: AppColors.onSurfaceVariant)),
        const SizedBox(height: 4),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerHighest,
            borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), topRight: Radius.circular(8)),
            border: const Border(bottom: BorderSide(color: AppColors.outline, width: 2)),
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: AppColors.outlineVariant),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            style: const TextStyle(fontSize: 16, color: AppColors.onSurface),
          ),
        ),
      ],
    );
  }

  Widget _buildGenderSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Sexe', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, letterSpacing: 0.1, color: AppColors.onSurfaceVariant)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.outlineVariant),
          ),
          child: Row(
            children: [
              _buildGenderOption(Gender.homme, Icons.male),
              _buildGenderOption(Gender.femme, Icons.female),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGenderOption(Gender gender, IconData icon) {
    final isSelected = _selectedGender == gender;
    final label = gender == Gender.homme ? 'Homme' : 'Femme';
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedGender = gender),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: isSelected ? AppColors.onPrimary : AppColors.onSurfaceVariant),
              const SizedBox(width: 8),
              Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, letterSpacing: 0.1,
                color: isSelected ? AppColors.onPrimary : AppColors.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfessionSelector() {
    const professions = {
      Profession.taxi: ('Taxi', Icons.local_taxi),
      Profession.chauffeurBus: ('Chauffeur bus', Icons.directions_bus),
      Profession.camion: ('Camion', Icons.local_shipping),
      Profession.mototaxi: ('Mototaxi', Icons.two_wheeler),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Profession', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, letterSpacing: 0.1, color: AppColors.onSurfaceVariant)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12, runSpacing: 12,
          children: professions.entries.map((entry) {
            final isSelected = _selectedProfession == entry.key;
            return GestureDetector(
              onTap: () => setState(() => _selectedProfession = entry.key),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primaryFixed : AppColors.surface,
                  borderRadius: BorderRadius.circular(9999),
                  border: Border.all(color: isSelected ? AppColors.primary : AppColors.outline, width: isSelected ? 2 : 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(entry.value.$2, size: 20,
                      color: isSelected ? AppColors.onPrimaryFixedVariant : AppColors.onSurfaceVariant),
                    const SizedBox(width: 8),
                    Text(entry.value.$1, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, letterSpacing: 0.1,
                      color: isSelected ? AppColors.onPrimaryFixedVariant : AppColors.onSurfaceVariant)),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
