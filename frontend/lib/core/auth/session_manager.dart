import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_repository.dart';
import 'auth_user.dart';
import 'token_storage.dart';
import 'user_role.dart';
import '../network/backend_api_client.dart';
import '../services/emailjs_service.dart';

sealed class AuthState {
  const AuthState();
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class EmailLinkSent extends AuthState {
  final String email;
  const EmailLinkSent(this.email);
}

class PhoneCodeSent extends AuthState {
  final String verificationId;
  final String phoneNumber;
  const PhoneCodeSent(this.verificationId, this.phoneNumber);
}

class Authenticated extends AuthState {
  final AuthUser user;
  const Authenticated(this.user);
}

class Unauthenticated extends AuthState {
  final String? reason;
  const Unauthenticated([this.reason]);
}

final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return SecureTokenStorage();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final apiClient = ref.watch(backendApiClientProvider);
  final tokenStorage = ref.watch(tokenStorageProvider);
  return AuthRepositoryImpl(apiClient: apiClient, tokenStorage: tokenStorage);
});

class SessionManager extends StateNotifier<AuthState> {
  final AuthRepository _authRepository;

  static const defaultUser = AuthUser(
    id: 'bypass-admin-id',
    username: 'admin',
    email: 'admin@caredrive.cm',
    role: UserRole.admin,
    fullName: 'Administrateur (Auth Désactivée)',
  );

  SessionManager(this._authRepository) : super(const Authenticated(defaultUser)) {
    checkSession();
  }

  Future<void> checkSession() async {
    final user = await _authRepository.getCurrentUser();
    if (!mounted) return;
    state = Authenticated(user ?? defaultUser);
  }

  /// Envoie un code OTP à 6 chiffres par e-mail via EmailJS
  Future<EmailSendResult> sendEmailOtp({
    required String email,
    required String recipientName,
    required String otpCode,
  }) async {
    if (mounted) state = const AuthLoading();
    try {
      final result = await EmailJsService().sendOtpEmail(
        toEmail: email,
        toName: recipientName,
        otpCode: otpCode,
      );
      if (mounted) {
        if (result.success) {
          state = EmailLinkSent(email);
        } else {
          state = const Unauthenticated('Échec de l\'envoi du mail OTP.');
        }
      }
      return result;
    } catch (e) {
      if (mounted) {
        state = Unauthenticated('Erreur EmailJS: ${e.toString()}');
      }
      return EmailSendResult(
        success: false,
        isRealEmailSent: false,
        error: e.toString(),
      );
    }
  }

  /// Envoie un lien de connexion sans mot de passe Firebase à l'adresse e-mail
  Future<bool> sendSignInLinkToEmail(String email) async {
    state = const AuthLoading();
    try {
      final success = await _authRepository.sendSignInLinkToEmail(email);
      if (success) {
        state = EmailLinkSent(email);
        return true;
      } else {
        state = const Unauthenticated('Échec de l\'envoi du lien e-mail.');
        return false;
      }
    } catch (e) {
      state = Unauthenticated('Erreur Firebase Auth: ${e.toString()}');
      return false;
    }
  }

  /// Finalise la connexion Firebase après clic sur le lien d'authentification e-mail
  Future<bool> handleEmailLinkSignIn({required String emailLink, String? email}) async {
    state = const AuthLoading();
    try {
      final user = await _authRepository.signInWithEmailLink(emailLink: emailLink, email: email);
      if (user != null) {
        state = Authenticated(user);
        return true;
      } else {
        state = const Unauthenticated('Échec de la validation du lien Firebase Auth.');
        return false;
      }
    } catch (e) {
      state = Unauthenticated('Erreur lors de la validation du lien: ${e.toString()}');
      return false;
    }
  }

  /// Démarre la vérification par numéro de téléphone (SMS OTP)
  Future<void> sendPhoneVerification({
    required String phoneNumber,
    required void Function(String verificationId) onCodeSent,
    required void Function(String error) onError,
  }) async {
    state = const AuthLoading();
    try {
      await _authRepository.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        onCodeSent: (verificationId, resendToken) {
          state = PhoneCodeSent(verificationId, phoneNumber);
          onCodeSent(verificationId);
        },
        onVerificationCompleted: (authUser) {
          state = Authenticated(authUser);
        },
        onVerificationFailed: (errorMessage) {
          state = Unauthenticated(errorMessage);
          onError(errorMessage);
        },
        onCodeAutoRetrievalTimeout: (verificationId) {
          state = PhoneCodeSent(verificationId, phoneNumber);
        },
      );
    } catch (e) {
      state = Unauthenticated('Erreur SMS Firebase Auth: ${e.toString()}');
      onError(e.toString());
    }
  }

  /// Valide le code OTP SMS reçu à 6 chiffres
  Future<bool> confirmPhoneOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    state = const AuthLoading();
    try {
      final user = await _authRepository.signInWithPhoneCode(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      if (user != null) {
        state = Authenticated(user);
        return true;
      } else {
        state = const Unauthenticated('Code SMS invalide.');
        return false;
      }
    } catch (e) {
      state = Unauthenticated('Erreur lors de la validation du code SMS: ${e.toString()}');
      return false;
    }
  }

  Future<bool> login(String username, String password) async {
    state = const AuthLoading();
    try {
      final user = await _authRepository.login(username, password);
      state = Authenticated(user);
      return true;
    } catch (_) {
      state = const Authenticated(defaultUser);
      return true;
    }
  }

  Future<void> logout() async {
    await _authRepository.logout();
    state = const Authenticated(defaultUser);
  }

  void forceLogout(String reason) {
    state = const Authenticated(defaultUser);
  }
}

final sessionManagerProvider = StateNotifierProvider<SessionManager, AuthState>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  return SessionManager(authRepository);
});

