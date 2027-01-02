import 'dart:async';
import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/platform/desktop_capabilities.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/widgets/caredrive_text_field.dart';
import '../../../../core/services/firebase_auth_service.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../../vision_test/presentation/providers/test_session_provider.dart';
import '../../../vision_test/presentation/providers/test_history_provider.dart';
import '../../../vision_test/domain/entities/driver_candidate.dart';
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;
  String? _successMessage;

  final FirebaseAuthService _firebaseAuthService = FirebaseAuthService();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // 1. CONNEXION PAR ADRESSE E-MAIL ET MOT DE PASSE (FIREBASE AUTH)
  // ---------------------------------------------------------------------------

  Future<void> _handleEmailPasswordLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      setState(() {
      _errorMessage = AppLocalizations.of(context)!.emailInvalide;
        _successMessage = null;
      });
      return;
    }

    if (password.isEmpty) {
      setState(() {
      _errorMessage = AppLocalizations.of(context)!.motDePasseRequisLogin;
        _successMessage = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      String uid;
      String? fallbackName;

      if (_firebaseAuthService.isFirebaseInitialized) {
        final userCred = await _firebaseAuthService.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        uid = userCred.user!.uid;
        fallbackName = userCred.user!.displayName;
      } else {
        // Mode Desktop local (ex. Linux natif sans SDK Firebase)
        uid = FirestoreService.hashEmail(email);
        fallbackName = email.split('@').first;
      }

      final loadedProfile = await FirestoreService().loadOrCreateUserProfile(
        uid: uid,
        email: email,
        fallbackName: fallbackName,
        authProvider: _firebaseAuthService.isFirebaseInitialized
            ? 'email_password'
            : 'local_desktop',
      );

      if (mounted) {
        ref.read(testSessionProvider.notifier).resetSession();
        ref.read(userProfileProvider.notifier).setProfile(loadedProfile);

        if (loadedProfile.isAdmin) {
          context.go('/admin');
          return;
        }

        // Auto-register a DriverCandidate from the user profile so
        // attestations/certificates screens find a default candidate.
        final names = loadedProfile.name.split(RegExp(r'\s+'));
        final firstName = names.isNotEmpty ? names.first : '';
        final lastName = names.length > 1 ? names.sublist(1).join(' ') : '';
        final candidate = DriverCandidate(
          id: 'AUTO-${DateTime.now().millisecondsSinceEpoch}',
          nationalId: '',
          firstName: firstName,
          lastName: lastName,
          birthDate: loadedProfile.birthDate ?? DateTime(1995, 1, 1),
          gender: (loadedProfile.gender.name.startsWith('f')) ? 'F' : 'M',
          phoneNumber: loadedProfile.phone ?? '',
          region: '',
          drivingLicenseNumber: '',
          licenseClassTargeted: LicenseClass.b,
        );
        ref.read(candidateProvider.notifier).register(candidate);

        unawaited(
          ref.read(testHistoryProvider.notifier).loadFromFirestore(
            uid: uid,
            email: email,
          ),
        );
        context.go('/dashboard');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = AppLocalizations.of(context)!.emailOuMotDePasseIncorrect;
        });
      }
    }
  }

  // ---------------------------------------------------------------------------
  // 2. CONNEXION VIA GOOGLE (GOOGLE SIGN-IN)
  // ---------------------------------------------------------------------------

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final userCred = await _firebaseAuthService.signInWithGoogle();
      final user = userCred?.user;

      if (user != null) {
        final email = user.email ?? 'conducteur.google@caredrive.cm';
        final loadedProfile = await FirestoreService().loadOrCreateUserProfile(
          uid: user.uid,
          email: email,
          fallbackName: user.displayName,
          fallbackPhotoUrl: user.photoURL,
          authProvider: 'google',
        );

        if (mounted) {
          ref.read(testSessionProvider.notifier).resetSession();
          ref.read(userProfileProvider.notifier).setProfile(loadedProfile);

          if (loadedProfile.isAdmin) {
            context.go('/admin');
            return;
          }

          final names = loadedProfile.name.split(RegExp(r'\s+'));
          final firstName = names.isNotEmpty ? names.first : '';
          final lastName = names.length > 1 ? names.sublist(1).join(' ') : '';
          final candidate = DriverCandidate(
            id: 'AUTO-${DateTime.now().millisecondsSinceEpoch}',
            nationalId: '',
            firstName: firstName,
            lastName: lastName,
            birthDate: loadedProfile.birthDate ?? DateTime(1995, 1, 1),
            gender: (loadedProfile.gender.name.startsWith('f')) ? 'F' : 'M',
            phoneNumber: loadedProfile.phone ?? '',
            region: '',
            drivingLicenseNumber: '',
            licenseClassTargeted: LicenseClass.b,
          );
          ref.read(candidateProvider.notifier).register(candidate);

          unawaited(
            ref.read(testHistoryProvider.notifier).loadFromFirestore(
              uid: user.uid,
              email: email,
            ),
          );
          context.go('/dashboard');
        }
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = AppLocalizations.of(context)!.connexionGoogleAnnulee;
        });
      }
    } catch (e) {
      debugPrint('AUTH_LOG: Erreur Google Sign-In: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = AppLocalizations.of(context)!.echecConnexionGoogle(e.toString());
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.primaryNavy, Color(0xFF0D284B), Color(0xFF1565C0)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Barre supérieure
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/dashboard');
                        }
                      },
                    ),
                    Text(AppLocalizations.of(context)!.connexionEspaceConducteur,
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Container(
                        padding: const EdgeInsets.all(24.0),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 25,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Center(
                                child: Image.asset(
                                  'assets/images/logo.png',
                                  height: 70,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.drive_eta_rounded,
                                    size: 60,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(AppLocalizations.of(context)!.bienvenueSurCaredriveAi,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryNavy,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                AppLocalizations.of(context)!.connectezVousSubtitle,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 24),

                              // -------------------------------------------------------------
                              // OPTION 1: BOUTON SE CONNECTER AVEC GOOGLE
                              // (Masqué sur Windows/Linux où google_sign_in natif est absent)
                              // -------------------------------------------------------------
                              if (DesktopCapabilities.supportsGoogleSignIn) ...[
                                OutlinedButton.icon(
                                  onPressed: _isLoading ? null : _handleGoogleSignIn,
                                  icon: Container(
                                    padding: const EdgeInsets.all(2),
                                    child: const Icon(
                                      Icons.g_mobiledata_rounded,
                                      size: 30,
                                      color: Color(0xFF4285F4),
                                    ),
                                  ),
                                  label: Text(AppLocalizations.of(context)!.continuerAvecGoogle,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.onSurface,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    side: const BorderSide(color: AppColors.outlineVariant, width: 1.5),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    backgroundColor: Colors.white,
                                    elevation: 1,
                                  ),
                                ),

                                const SizedBox(height: 20),

                                // SÉPARATEUR "OU"
                                Row(
                                  children: [
                                    const Expanded(child: Divider(color: AppColors.outlineVariant)),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                      child: Text(AppLocalizations.of(context)!.ouAvecVotreEMail,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
                                        ),
                                      ),
                                    ),
                                    const Expanded(child: Divider(color: AppColors.outlineVariant)),
                                  ],
                                ),

                                const SizedBox(height: 20),
                              ],

                              // MESSAGES D'ERREUR OU DE SUCCÈS
                              if (_errorMessage != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.errorContainer,
                                    borderRadius: BorderRadius.circular(12),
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
                                const SizedBox(height: 14),
                              ],

                              if (_successMessage != null) ...[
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
                                          _successMessage!,
                                          style: const TextStyle(color: AppColors.mainGreen, fontSize: 12, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],

                              // -------------------------------------------------------------
                              // OPTION 2: FORMULAIRE CONNEXION E-MAIL & MOT DE PASSE
                              // -------------------------------------------------------------
                              CaredriveTextField(
                                controller: _emailController,
                                label: AppLocalizations.of(context)!.adresseEmail,
                                hintText: 'exemple@caredrive.cm',
                                prefixIcon: Icons.email_outlined,
                                keyboardType: TextInputType.emailAddress,
                              ),
                              const SizedBox(height: 14),
                              CaredriveTextField(
                                controller: _passwordController,
                                label: AppLocalizations.of(context)!.motDePasse,
                                hintText: '••••••••',
                                prefixIcon: Icons.lock_outline_rounded,
                                obscureText: _obscurePassword,
                                suffix: IconButton(
                                  icon: Icon(
                                    _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                    color: AppColors.onSurfaceVariant,
                                    size: 20,
                                  ),
                                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                ),
                              ),
                              const SizedBox(height: 20),
                              CaredriveButton(
                                label: AppLocalizations.of(context)!.seConnecter,
                                icon: Icons.login_rounded,
                                isLoading: _isLoading,
                                onPressed: _handleEmailPasswordLogin,
                              ),

                              const SizedBox(height: 24),

                              // LIEN CREER UN PROFIL
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(AppLocalizations.of(context)!.nouveauConducteur,
                                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                                  ),
                                  GestureDetector(
                                    onTap: () => context.push('/create-profile'),
                                    child: Text(AppLocalizations.of(context)!.creerUnProfil,
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
