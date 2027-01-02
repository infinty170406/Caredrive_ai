import 'dart:async';
import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';
import '../../../../core/auth/session_manager.dart';
import '../../../../core/services/firebase_auth_service.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../vision_test/presentation/providers/test_session_provider.dart';
import '../../../vision_test/presentation/providers/test_history_provider.dart';
import '../providers/profile_provider.dart';

class CreateProfileScreen extends ConsumerStatefulWidget {
  const CreateProfileScreen({super.key});

  @override
  ConsumerState<CreateProfileScreen> createState() => _CreateProfileScreenState();
}

class _CreateProfileScreenState extends ConsumerState<CreateProfileScreen> {
  final _nameController = TextEditingController();
  final _birthDateController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _otpController = TextEditingController();
  final _picker = ImagePicker();

  File? _photoFile;
  DateTime? _selectedBirthDate;
  Gender? _selectedGender;
  Profession? _selectedProfession;

  // 1: Infos & Mot de Passe, 2: Vérification OTP E-mail
  int _currentStep = 1;
  bool _isSendingEmail = false;
  bool _isSaving = false;
  bool _isVerifyingOtp = false;
  bool _obscurePassword = true;
  String? _generatedOtp;
  String? _statusMessage;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(() {
      if (mounted) setState(() {});
    });

    final profileState = ref.read(userProfileProvider);
    final profile = profileState.profile;
    if (profile != null) {
      _nameController.text = profile.name;
      if (profile.birthDate != null) {
        _selectedBirthDate = profile.birthDate;
        _birthDateController.text =
            '${profile.birthDate!.day.toString().padLeft(2, '0')}/'
            '${profile.birthDate!.month.toString().padLeft(2, '0')}/${profile.birthDate!.year}';
      } else if (profile.age > 0) {
        final estimatedYear = DateTime.now().year - profile.age;
        _selectedBirthDate = DateTime(estimatedYear, 1, 1);
        _birthDateController.text = '01/01/$estimatedYear';
      }
      if (profile.email != null && profile.email!.isNotEmpty) {
        _emailController.text = profile.email!;
      }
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

  bool _isPasswordStrong(String password) {
    if (password.length < 8) return false;
    final hasUppercase = password.contains(RegExp(r'[A-Z]'));
    final hasLowercase = password.contains(RegExp(r'[a-z]'));
    final hasDigits = password.contains(RegExp(r'[0-9]'));
    final hasSpecialCharacters = password.contains(RegExp(r'[^a-zA-Z0-9]'));
    return hasUppercase && hasLowercase && hasDigits && hasSpecialCharacters;
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedBirthDate ?? DateTime(now.year - 30),
      firstDate: DateTime(now.year - 100),
      lastDate: now,
      helpText: 'Date de naissance',
    );
    if (picked != null) {
      setState(() {
        _selectedBirthDate = picked;
        _birthDateController.text =
            '${picked.day.toString().padLeft(2, '0')}/'
            '${picked.month.toString().padLeft(2, '0')}/${picked.year}';
      });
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
          try { return DateTime(y, m, d); } catch (_) {}
        }
      }
    }
    return DateTime.tryParse(value);
  }

  /// Modification directe du profil sans exigence d'OTP pour un utilisateur existant
  Future<void> _handleDirectProfileUpdate() async {
    final name = _nameController.text.trim();
    final birthText = _birthDateController.text.trim();
    final email = _emailController.text.trim();

    if (name.isEmpty) {
      setState(() => _errorMessage = AppLocalizations.of(context)!.veuillezSaisirVotreNomComplet);
      return;
    }

    if (birthText.isEmpty) {
      setState(() => _errorMessage = AppLocalizations.of(context)!.veuillezSelectionnerVotreDateDeNaissance);
      return;
    }

    final birthDate = _selectedBirthDate ?? _parseBirthDate(birthText);
    if (birthDate == null) {
      setState(() => _errorMessage = AppLocalizations.of(context)!.veuillezIndiquerUneDateDeNaissanceValide);
      return;
    }

    if (_selectedGender == null) {
      setState(() => _errorMessage = AppLocalizations.of(context)!.veuillezSelectionnerVotreSexe);
      return;
    }

    if (_selectedProfession == null) {
      setState(() => _errorMessage = AppLocalizations.of(context)!.veuillezChoisirVotreProfession);
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
      _statusMessage = null;
    });

    int calculatedAge = 30;
    final now = DateTime.now();
    calculatedAge = now.year - birthDate.year;
    if (now.month < birthDate.month || (now.month == birthDate.month && now.day < birthDate.day)) {
      calculatedAge--;
    }
    calculatedAge = calculatedAge.clamp(16, 120);

    final uid = FirebaseAuthService().currentUserOrNull?.uid ?? FirestoreService.hashEmail(email);

    try {
      await FirestoreService().saveOrUpdateUserProfile(
        uid: uid,
        email: email,
        displayName: name,
        age: calculatedAge,
        birthDate: birthDate,
        gender: _selectedGender?.name,
        profession: _selectedProfession?.name,
        photoUrl: _photoFile?.path,
        authProvider: 'email_password',
      );
    } catch (e) {
      debugPrint('FIRESTORE_LOG: Erreur écriture Firestore: $e');
    }

    final updatedProfile = UserProfile(
      name: name,
      age: calculatedAge,
      birthDate: birthDate,
      gender: _selectedGender!,
      profession: _selectedProfession!,
      photoUrl: _photoFile?.path,
      email: email.isNotEmpty ? email : ref.read(userProfileProvider).profile?.email,
    );

    ref.read(userProfileProvider.notifier).setProfile(updatedProfile);

    if (mounted) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil mis à jour avec succès !'),
          backgroundColor: AppColors.mainGreen,
        ),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/profile');
      }
    }
  }

  /// ÉTAPE 1 -> ÉTAPE 2 : Validation des infos et mot de passe + envoi du code OTP par E-mail
  Future<void> _handleNextStep() async {
    final name = _nameController.text.trim();
    final birthText = _birthDateController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (name.isEmpty) {
      setState(() => _errorMessage = AppLocalizations.of(context)!.veuillezSaisirVotreNomComplet);
      return;
    }

    if (birthText.isEmpty) {
      setState(() => _errorMessage = AppLocalizations.of(context)!.veuillezSelectionnerVotreDateDeNaissance);
      return;
    }

    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (email.isEmpty || !emailRegex.hasMatch(email)) {
      setState(() => _errorMessage = AppLocalizations.of(context)!.veuillezSaisirUneAdresseEmailValide);
      return;
    }

    if (password.length < 8) {
      setState(() => _errorMessage = AppLocalizations.of(context)!.leMotDePasseDoitContenirAuMoins8Caracteres);
      return;
    }

    if (!_isPasswordStrong(password)) {
      setState(() => _errorMessage = AppLocalizations.of(context)!.leMotDePasseComplexiteExigee);
      return;
    }

    final birthDate = _selectedBirthDate ?? _parseBirthDate(birthText);
    if (birthDate == null) {
      setState(() => _errorMessage = AppLocalizations.of(context)!.veuillezIndiquerUneDateDeNaissanceValide);
      return;
    }

    if (_selectedGender == null) {
      setState(() => _errorMessage = AppLocalizations.of(context)!.veuillezSelectionnerVotreSexe);
      return;
    }

    if (_selectedProfession == null) {
      setState(() => _errorMessage = AppLocalizations.of(context)!.veuillezChoisirVotreProfession);
      return;
    }

    final otpCode = (100000 + Random().nextInt(900000)).toString();

    setState(() {
      _isSendingEmail = true;
      _errorMessage = null;
      _statusMessage = null;
    });

    try {
      final result = await ref.read(sessionManagerProvider.notifier).sendEmailOtp(
        email: email,
        recipientName: name,
        otpCode: otpCode,
      );

      if (mounted) {
        setState(() => _isSendingEmail = false);
        if (result.success) {
          setState(() {
            _generatedOtp = otpCode;
            _currentStep = 2;
            if (result.isRealEmailSent) {
              _statusMessage = 'Un code OTP à 6 chiffres a été envoyé à $email.';
            } else {
              _statusMessage = 'Code OTP généré à saisir : $otpCode\n'
                  '(Note: Service e-mail non configuré ou indisponible. Utilisez le code ci-dessus pour valider).';
            }
          });
        } else {
          setState(() {
            _errorMessage = 'Échec de l\'envoi du code OTP. Veuillez réessayer.';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSendingEmail = false;
          _errorMessage = 'Erreur lors de l\'envoi du code OTP : ${e.toString()}';
        });
      }
    }
  }

  /// ÉTAPE 2 -> DASHBOARD : Vérification OTP, création de compte Firebase Auth & Firestore
  Future<void> _handleFinishRegistration() async {
    final enteredOtp = _otpController.text.trim();
    if (enteredOtp.isEmpty || enteredOtp.length < 6) {
      setState(() {
        _errorMessage = AppLocalizations.of(context)!.veuillezSaisirLeCodeOtpRecu;
      });
      return;
    }

    setState(() {
      _isVerifyingOtp = true;
      _errorMessage = null;
    });

    if (_generatedOtp != null && enteredOtp != _generatedOtp) {
      setState(() {
        _isVerifyingOtp = false;
        _errorMessage = AppLocalizations.of(context)!.leCodeOtpSaisiEstIncorrect;
      });
      return;
    }

    final email = _emailController.text.trim();
    final name = _nameController.text.trim();
    final password = _passwordController.text.trim();
    
    final birthDate = _selectedBirthDate ?? _parseBirthDate(_birthDateController.text.trim());
    int calculatedAge = 30;
    if (birthDate != null) {
      final now = DateTime.now();
      calculatedAge = now.year - birthDate.year;
      if (now.month < birthDate.month || (now.month == birthDate.month && now.day < birthDate.day)) {
        calculatedAge--;
      }
      calculatedAge = calculatedAge.clamp(16, 120);
    }

    try {
      // 1. Création du compte dans Firebase Auth (si SDK Firebase initialisé)
      UserCredential? userCred;
      if (FirebaseAuthService().isFirebaseInitialized) {
        try {
          userCred = await FirebaseAuthService().createUserWithEmailAndPassword(
            email: email,
            password: password,
          );
        } catch (e) {
          debugPrint('REGISTER_LOG: Note Firebase Auth: $e');
          try {
            userCred = await FirebaseAuthService().signInWithEmailAndPassword(
              email: email,
              password: password,
            );
          } catch (_) {}
        }
      }

      final uid = userCred?.user?.uid ?? FirebaseAuthService().currentUserOrNull?.uid ?? FirestoreService.hashEmail(email);

      // 2. Sauvegarde distante dans Firestore avec l'UID de ce nouvel utilisateur
      try {
        await FirestoreService().saveOrUpdateUserProfile(
          uid: uid,
          email: email,
          displayName: name,
          age: calculatedAge,
          birthDate: birthDate,
          gender: _selectedGender?.name,
          profession: _selectedProfession?.name,
          photoUrl: _photoFile?.path,
          authProvider: 'email_password',
        );
      } catch (e) {
        debugPrint('FIRESTORE_LOG: Erreur écriture Firestore: $e');
      }

      // 3. Stockage local et réinitialisation de session
      final profile = UserProfile(
        name: name,
        age: calculatedAge,
        birthDate: birthDate,
        gender: _selectedGender!,
        profession: _selectedProfession!,
        photoUrl: _photoFile?.path,
        email: email,
      );

      ref.read(userProfileProvider.notifier).setProfile(profile);
      ref.read(testSessionProvider.notifier).resetSession();
      unawaited(
        ref.read(testHistoryProvider.notifier).loadFromFirestore(
          uid: uid,
          email: email,
        ),
      );

      if (mounted) {
        setState(() => _isVerifyingOtp = false);
        context.go('/dashboard');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isVerifyingOtp = false;
          _errorMessage = 'Erreur lors de la création du profil : ${e.toString()}';
        });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _birthDateController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditMode = ref.watch(userProfileProvider).profile != null;
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (_currentStep == 2) {
              setState(() {
                _currentStep = 1;
                _errorMessage = null;
              });
            } else {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/onboarding');
              }
            }
          },
        ),
        title: Text(
          isEditMode
              ? l10n.modifierLeProfil
              : (_currentStep == 1 ? l10n.creationDuProfilTitle : l10n.verificationEMailRequise),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.onSurface,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: DesktopCenteredContent(
          maxWidth: 640,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
            children: [
              const SizedBox(height: 16),
              if (!isEditMode) _buildStepProgressHeader(),

              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: AppColors.error, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              if (_statusMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.successContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.mainGreen.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline_rounded, color: AppColors.mainGreen, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _statusMessage!,
                          style: const TextStyle(color: AppColors.mainGreen, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              if (_currentStep == 1) _buildStep1ProfileForm() else _buildStep2OtpForm(),

              const SizedBox(height: 32),
            ],
          ),
        ),
        ),
      ),
    );
  }

  /// Header indiquant la progression dans les étapes
  Widget _buildStepProgressHeader() {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Row(
        children: [
          _buildStepBadge(step: 1, title: l10n.infosEtSecurite),
          Expanded(
            child: Container(
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              color: _currentStep >= 2 ? AppColors.primary : AppColors.outlineVariant,
            ),
          ),
          _buildStepBadge(step: 2, title: l10n.validationOtp),
        ],
      ),
    );
  }

  Widget _buildStepBadge({required int step, required String title}) {
    final isActive = _currentStep == step;
    final isCompleted = _currentStep > step;
    return Row(
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: isCompleted
              ? AppColors.mainGreen
              : (isActive ? AppColors.primary : AppColors.outlineVariant),
          child: isCompleted
              ? const Icon(Icons.check, size: 14, color: Colors.white)
              : Text(
                  '$step',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isActive ? AppColors.onPrimary : AppColors.onSurfaceVariant,
                  ),
                ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isActive || isCompleted ? FontWeight.bold : FontWeight.normal,
            color: isActive || isCompleted ? AppColors.onSurface : AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  /// ÉTAPE 1 : Profil + Mot de Passe Sécurisé
  Widget _buildStep1ProfileForm() {
    final isEditMode = ref.watch(userProfileProvider).profile != null;
    final l10n = AppLocalizations.of(context)!;
    final initials = _nameController.text.isNotEmpty
        ? _nameController.text
            .split(' ')
            .map((e) => e.isNotEmpty ? e[0].toUpperCase() : '')
            .take(2)
            .join()
        : 'CD';

    return Column(
      children: [
        Container(
          width: 100,
          height: 100,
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
                          fontSize: 32,
                        ),
                  ),
                ),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: _pickPhoto,
          icon: const Icon(Icons.add_a_photo, size: 18),
          label: Text(_photoFile != null ? l10n.changerLaPhoto : l10n.ajouterUnePhoto),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            backgroundColor: AppColors.surfaceContainerLow,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(9999),
            ),
          ),
        ),
        const SizedBox(height: 24),

        _buildInputField(
          label: l10n.nomComplet,
          controller: _nameController,
          hint: l10n.saisissezVotreNomEtPrenom,
        ),
        const SizedBox(height: 16),

        _buildInputField(
          label: l10n.adresseEmail,
          controller: _emailController,
          hint: 'conducteur@exemple.com',
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 16),

        if (!isEditMode) ...[
          _buildInputField(
            label: l10n.motDePasseLabel,
            controller: _passwordController,
            hint: '••••••••',
            obscureText: _obscurePassword,
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: AppColors.onSurfaceVariant,
                size: 20,
              ),
              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
          const SizedBox(height: 10),

          _buildPasswordRequirements(),
          const SizedBox(height: 16),
        ],

        TextFormField(
          controller: _birthDateController,
          readOnly: true,
          onTap: _pickBirthDate,
          decoration: InputDecoration(
            labelText: l10n.dateDeNaissanceLabelField,
            hintText: l10n.dateDeNaissanceHintSelect,
            suffixIcon: const Icon(Icons.calendar_today_rounded, size: 20, color: AppColors.primary),
          ),
        ),
        const SizedBox(height: 20),

        _buildGenderSelector(),
        const SizedBox(height: 20),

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
                    Text(
                      l10n.optimisationIa,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.caredriveAdapteAutomatiquementLaSensibiliteDesTestsVisuels,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.onSurfaceVariant,
                            fontSize: 12,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        CaredriveButton(
          label: isEditMode ? 'Enregistrer les modifications' : l10n.envoyerLeCodeDeVerification,
          icon: isEditMode ? Icons.check_circle_outline_rounded : Icons.arrow_forward_rounded,
          isLoading: isEditMode ? _isSaving : _isSendingEmail,
          variant: ButtonVariant.rounded,
          onPressed: isEditMode ? _handleDirectProfileUpdate : _handleNextStep,
        ),
      ],
    );
  }

  /// Liste dynamique des critères du mot de passe
  Widget _buildPasswordRequirements() {
    final l10n = AppLocalizations.of(context)!;
    final pwd = _passwordController.text;
    final hasMinLength = pwd.length >= 8;
    final hasUppercase = pwd.contains(RegExp(r'[A-Z]'));
    final hasLowercase = pwd.contains(RegExp(r'[a-z]'));
    final hasDigit = pwd.contains(RegExp(r'[0-9]'));
    final hasSpecial = pwd.contains(RegExp(r'[^a-zA-Z0-9]'));

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.exigencesDuMotDePasse,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 6),
          _buildRequirementItem(l10n.pwdReq8Chars, hasMinLength),
          _buildRequirementItem(l10n.pwdReq1Upper, hasUppercase),
          _buildRequirementItem(l10n.pwdReq1Lower, hasLowercase),
          _buildRequirementItem(l10n.pwdReq1Digit, hasDigit),
          _buildRequirementItem(l10n.pwdReq1Special, hasSpecial),
        ],
      ),
    );
  }

  Widget _buildRequirementItem(String text, bool isMet) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(
            isMet ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            size: 16,
            color: isMet ? AppColors.mainGreen : AppColors.outline,
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              color: isMet ? AppColors.mainGreen : AppColors.onSurfaceVariant,
              fontWeight: isMet ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  /// ÉTAPE 2 : Saisie du code OTP E-mail à 6 chiffres et validation finale
  Widget _buildStep2OtpForm() {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.mainBlue.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              const CircleAvatar(
                radius: 30,
                backgroundColor: AppColors.primaryFixed,
                child: Icon(Icons.mark_email_read_rounded, color: AppColors.mainBlue, size: 32),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.verificationEMailRequise,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.onSurface),
              ),
              const SizedBox(height: 6),
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: const TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
                  children: [
                    TextSpan(text: l10n.unCodeDeVerificationA6ChiffresAEte),
                    TextSpan(
                      text: _emailController.text.trim(),
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.mainBlue),
                    ),
                    TextSpan(text: l10n.saisissezLeCiDessousPourCreerVotre),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        _buildInputField(
          label: l10n.codeOtp6Chiffres,
          controller: _otpController,
          hint: 'Ex: 123456',
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 24),

        CaredriveButton(
          label: l10n.validerEtCreerMonProfil,
          icon: Icons.check_circle_rounded,
          isLoading: _isVerifyingOtp,
          variant: ButtonVariant.rounded,
          onPressed: _handleFinishRegistration,
        ),
      ],
    );
  }

  Widget _buildInputField({
    required String label,
    required TextEditingController controller,
    String? hint,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.5,
            color: AppColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          decoration: const BoxDecoration(
            color: AppColors.surfaceContainerHighest,
            borderRadius: BorderRadius.only(topLeft: Radius.circular(8), topRight: Radius.circular(8)),
            border: Border(bottom: BorderSide(color: AppColors.outline, width: 2)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: keyboardType,
                  obscureText: obscureText,
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: const TextStyle(color: AppColors.outlineVariant),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  style: const TextStyle(fontSize: 15, color: AppColors.onSurface),
                ),
              ),
              if (suffixIcon != null) suffixIcon,
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGenderSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context)!.sexe,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.1,
            color: AppColors.onSurfaceVariant,
          ),
        ),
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
    final l10n = AppLocalizations.of(context)!;
    final isSelected = _selectedGender == gender;
    final label = gender == Gender.homme ? l10n.homme : l10n.femme;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedGender = gender),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: isSelected ? AppColors.onPrimary : AppColors.onSurfaceVariant),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.1,
                  color: isSelected ? AppColors.onPrimary : AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfessionSelector() {
    final l10n = AppLocalizations.of(context)!;
    final professions = {
      Profession.taxi: (l10n.jobTaxi, Icons.local_taxi),
      Profession.chauffeurBus: (l10n.jobChauffeurBus, Icons.directions_bus),
      Profession.camion: (l10n.jobCamion, Icons.local_shipping),
      Profession.mototaxi: (l10n.jobMototaxi, Icons.two_wheeler),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.profession,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.1,
            color: AppColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: professions.entries.map((entry) {
            final isSelected = _selectedProfession == entry.key;
            return GestureDetector(
              onTap: () => setState(() => _selectedProfession = entry.key),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primaryFixed : AppColors.surface,
                  borderRadius: BorderRadius.circular(9999),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.outline,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      entry.value.$2,
                      size: 18,
                      color: isSelected ? AppColors.onPrimaryFixedVariant : AppColors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      entry.value.$1,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.1,
                        color: isSelected ? AppColors.onPrimaryFixedVariant : AppColors.onSurfaceVariant,
                      ),
                    ),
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
