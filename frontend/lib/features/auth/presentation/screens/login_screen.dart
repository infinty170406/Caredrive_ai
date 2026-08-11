import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/widgets/caredrive_text_field.dart';
import '../../../../core/network/backend_api_client.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  String _selectedRole = 'ROLE_PATIENT';
  bool _isOfflineMode = false;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    if (_isOfflineMode || _selectedRole == 'ROLE_PATIENT') {
      await Future.delayed(const Duration(milliseconds: 400));
      
      ref.read(userProfileProvider.notifier).setProfile(
        UserProfile(
          name: _identifierController.text.trim().isNotEmpty
              ? _identifierController.text.trim()
              : 'Patient (Candidat au Permis)',
          age: 32,
          gender: Gender.homme,
          profession: Profession.taxi,
        ),
      );

      if (mounted) {
        setState(() => _isLoading = false);
        context.go('/dashboard');
      }
      return;
    }

    final apiClient = ref.read(backendApiClientProvider);
    final response = await apiClient.login(
      _identifierController.text.trim(),
      _passwordController.text,
    );

    if (mounted) {
      setState(() => _isLoading = false);

      if (response['success'] != false) {
        ref.read(userProfileProvider.notifier).setProfile(
          UserProfile(
            name: _identifierController.text.trim(),
            age: 35,
            gender: Gender.homme,
            profession: Profession.taxi,
          ),
        );
        context.go('/dashboard');
      } else {
        setState(() {
          _errorMessage = response['message'] ?? 'Erreur d\'authentification avec Keycloak / IAM';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final healthAsync = ref.watch(backendHealthProvider);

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
              // Top Bar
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
                    const Text(
                      'Connexion Sécurisée',
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Container(
                        padding: const EdgeInsets.all(28.0),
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
                                  height: 90,
                                  fit: BoxFit.contain,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Plateforme Dépistage Visuel IA & Permis',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Health Status indicator
                              healthAsync.when(
                                data: (isOnline) => Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: isOnline
                                        ? AppColors.successContainer
                                        : AppColors.warningContainer,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        isOnline ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                                        size: 16,
                                        color: isOnline ? AppColors.mainGreen : AppColors.warning,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          isOnline
                                              ? 'IAM / Gateway Médical Connecté'
                                              : 'Mode Hors-Ligne (Données Locales)',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: isOnline ? AppColors.mainGreen : AppColors.warning,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                loading: () => const LinearProgressIndicator(minHeight: 2),
                                error: (_, __) => const SizedBox.shrink(),
                              ),
                              const SizedBox(height: 16),

                              if (_errorMessage != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.errorContainer,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    _errorMessage!,
                                    style: const TextStyle(color: AppColors.error, fontSize: 13),
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],

                              // Role Selection
                              const Text(
                                'Profil Utilisateur',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                initialValue: _selectedRole,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  prefixIcon: const Icon(Icons.badge_outlined, color: AppColors.mainBlue),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'ROLE_PATIENT',
                                    child: Text('Patient / Candidat au Permis', overflow: TextOverflow.ellipsis),
                                  ),
                                  DropdownMenuItem(
                                    value: 'ROLE_EXAMINER',
                                    child: Text('Agent Dépisteur / Examinateur', overflow: TextOverflow.ellipsis),
                                  ),
                                  DropdownMenuItem(
                                    value: 'ROLE_DOCTOR',
                                    child: Text('Médecin Ophtalmologiste', overflow: TextOverflow.ellipsis),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val != null) setState(() => _selectedRole = val);
                                },
                              ),
                              const SizedBox(height: 16),

                              // Name / Identifier
                              CaredriveTextField(
                                controller: _identifierController,
                                labelText: 'Nom & Prénom / N° CNI',
                                prefixIcon: Icons.person_outline_rounded,
                              ),
                              const SizedBox(height: 16),

                              // Password (if applicable)
                              if (_selectedRole != 'ROLE_PATIENT') ...[
                                CaredriveTextField(
                                  controller: _passwordController,
                                  labelText: 'Mot de passe IAM Keycloak',
                                  obscureText: true,
                                  prefixIcon: Icons.lock_outline_rounded,
                                ),
                                const SizedBox(height: 12),
                              ],

                              // Biometric & Quick Sign-in Mockups
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () {
                                        _identifierController.text = 'Jean Dupont';
                                        _handleLogin();
                                      },
                                      icon: const Icon(Icons.fingerprint_rounded, color: AppColors.mainBlue),
                                      label: const Text('Biométrie'),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        side: const BorderSide(color: AppColors.outline),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () {
                                        _identifierController.text = 'Conducteur Démo';
                                        _handleLogin();
                                      },
                                      icon: const Icon(Icons.g_mobiledata_rounded, size: 24, color: AppColors.mainGreen),
                                      label: const Text('Compte IA'),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        side: const BorderSide(color: AppColors.outline),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),

                              // Submit Button
                              CaredriveButton(
                                label: 'Accéder à mon Évaluation',
                                icon: Icons.arrow_forward_rounded,
                                isLoading: _isLoading,
                                onPressed: _handleLogin,
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text(
                                    'Nouveau conducteur ? ',
                                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                                  ),
                                  GestureDetector(
                                    onTap: () => context.push('/create-profile'),
                                    child: const Text(
                                      'Créer un Profil',
                                      style: TextStyle(
                                        color: AppColors.mainBlue,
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
