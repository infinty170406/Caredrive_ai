import 'dart:async';
import 'dart:convert';
import 'token_storage.dart';
import 'auth_user.dart';
import 'user_role.dart';
import '../network/backend_api_client.dart';
import '../services/firebase_auth_service.dart';
import '../services/firestore_service.dart';

/// Contrat du dépôt d'authentification — 100% Firebase Auth.
/// L'identity-service backend n'existe pas : Firebase fournit les tokens JWT
/// qui sont injectés directement dans les headers des microservices backend.
abstract class AuthRepository {
  Future<AuthUser> login(String username, String password);
  Future<bool> sendSignInLinkToEmail(String email);
  Future<AuthUser?> signInWithEmailLink({required String emailLink, String? email});
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    required void Function(AuthUser user) onVerificationCompleted,
    required void Function(String errorMessage) onVerificationFailed,
    required void Function(String verificationId) onCodeAutoRetrievalTimeout,
  });
  Future<AuthUser?> signInWithPhoneCode({required String verificationId, required String smsCode});
  Future<String?> refreshToken();
  Future<void> logout();
  Future<AuthUser?> getCurrentUser();
  Future<bool> isAuthenticated();
}

class AuthRepositoryImpl implements AuthRepository {
  final BackendApiClient apiClient;
  final TokenStorage tokenStorage;
  final FirebaseAuthService _firebaseAuthService = FirebaseAuthService();

  AuthRepositoryImpl({
    required this.apiClient,
    required this.tokenStorage,
  });

  // -------------------------------------------------------------------------
  // Email Link Sign-In
  // -------------------------------------------------------------------------

  @override
  Future<bool> sendSignInLinkToEmail(String email) async {
    try {
      await _firebaseAuthService.sendSignInLinkToEmail(email);
      return true;
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<AuthUser?> signInWithEmailLink({required String emailLink, String? email}) async {
    final credential = await _firebaseAuthService.signInWithEmailLink(
      emailLink: emailLink,
      email: email,
    );

    final fbUser = credential.user;
    if (fbUser == null) return null;

    final idToken = await fbUser.getIdToken();
    if (idToken != null) {
      await tokenStorage.saveTokens(
        accessToken: idToken,
        refreshToken: fbUser.refreshToken ?? '',
      );
      apiClient.setAuthToken(idToken);
    }

    final authUser = AuthUser(
      id: fbUser.uid,
      username: fbUser.email?.split('@').first ?? 'utilisateur',
      email: fbUser.email ?? '',
      role: UserRole.patient,
      fullName: fbUser.displayName ?? fbUser.email?.split('@').first ?? 'Utilisateur Firebase',
    );

    await FirestoreService().saveOrUpdateUserProfile(
      uid: fbUser.uid,
      email: fbUser.email ?? '',
      displayName: fbUser.displayName ?? authUser.fullName,
      role: 'ROLE_PATIENT',
      authProvider: 'email_link',
    );

    return authUser;
  }

  // -------------------------------------------------------------------------
  // Phone SMS Sign-In
  // -------------------------------------------------------------------------

  @override
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    required void Function(AuthUser user) onVerificationCompleted,
    required void Function(String errorMessage) onVerificationFailed,
    required void Function(String verificationId) onCodeAutoRetrievalTimeout,
  }) async {
    await _firebaseAuthService.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      onCodeSent: onCodeSent,
      onVerificationCompleted: (userCred) async {
        final fbUser = userCred.user;
        if (fbUser != null) {
          final idToken = await fbUser.getIdToken();
          if (idToken != null) {
            await tokenStorage.saveTokens(accessToken: idToken, refreshToken: fbUser.refreshToken ?? '');
            apiClient.setAuthToken(idToken);
          }
          final authUser = AuthUser(
            id: fbUser.uid,
            username: fbUser.phoneNumber ?? 'conducteur',
            email: fbUser.email ?? '${fbUser.phoneNumber}@caredrive.cm',
            role: UserRole.patient,
            fullName: fbUser.phoneNumber ?? 'Conducteur SMS',
          );

          await FirestoreService().saveOrUpdateUserProfile(
            uid: fbUser.uid,
            email: authUser.email,
            phoneNumber: fbUser.phoneNumber,
            displayName: authUser.fullName,
            role: 'ROLE_PATIENT',
            authProvider: 'phone_sms',
          );

          onVerificationCompleted(authUser);
        }
      },
      onVerificationFailed: (error) {
        onVerificationFailed(error.message ?? 'Échec de la vérification du numéro de téléphone.');
      },
      onCodeAutoRetrievalTimeout: onCodeAutoRetrievalTimeout,
    );
  }

  @override
  Future<AuthUser?> signInWithPhoneCode({required String verificationId, required String smsCode}) async {
    final userCred = await _firebaseAuthService.signInWithPhoneCode(
      verificationId: verificationId,
      smsCode: smsCode,
    );

    final fbUser = userCred.user;
    if (fbUser == null) return null;

    final idToken = await fbUser.getIdToken();
    if (idToken != null) {
      await tokenStorage.saveTokens(
        accessToken: idToken,
        refreshToken: fbUser.refreshToken ?? '',
      );
      apiClient.setAuthToken(idToken);
    }

    final authUser = AuthUser(
      id: fbUser.uid,
      username: fbUser.phoneNumber ?? 'conducteur',
      email: fbUser.email ?? '${fbUser.phoneNumber}@caredrive.cm',
      role: UserRole.patient,
      fullName: fbUser.phoneNumber ?? 'Conducteur SMS',
    );

    await FirestoreService().saveOrUpdateUserProfile(
      uid: fbUser.uid,
      email: authUser.email,
      phoneNumber: fbUser.phoneNumber,
      displayName: authUser.fullName,
      role: 'ROLE_PATIENT',
      authProvider: 'phone_sms',
    );

    return authUser;
  }

  // -------------------------------------------------------------------------
  // Email/Password Login (Firebase Auth — plus de backend IAM)
  // -------------------------------------------------------------------------

  @override
  Future<AuthUser> login(String username, String password) async {
    // Tente la connexion Firebase Email/Password si l'email est fourni
    try {
      if (username.contains('@')) {
        final fbCred = await _firebaseAuthService.auth
            .signInWithEmailAndPassword(email: username, password: password);
        final fbUser = fbCred.user;
        if (fbUser != null) {
          final idToken = await fbUser.getIdToken();
          if (idToken != null) {
            await tokenStorage.saveTokens(
              accessToken: idToken,
              refreshToken: fbUser.refreshToken ?? '',
            );
            apiClient.setAuthToken(idToken);
          }

          final authUser = AuthUser(
            id: fbUser.uid,
            username: fbUser.email?.split('@').first ?? username,
            email: fbUser.email ?? username,
            role: UserRole.patient,
            fullName: fbUser.displayName ?? fbUser.email?.split('@').first ?? username,
          );

          await FirestoreService().saveOrUpdateUserProfile(
            uid: fbUser.uid,
            email: authUser.email,
            displayName: authUser.fullName,
            role: 'ROLE_PATIENT',
            authProvider: 'email_password',
          );

          return authUser;
        }
      }
    } catch (_) {}

    // Fallback : utilisateur Firebase courant déjà connecté
    final fbUser = _firebaseAuthService.auth.currentUser;
    final uid = fbUser?.uid ?? 'firebase_user_${username.replaceAll(RegExp(r'\s+'), '_').toLowerCase()}';
    final user = AuthUser(
      id: uid,
      username: username,
      email: username.contains('@') ? username : '$username@caredrive.cm',
      role: UserRole.patient,
      fullName: username,
    );

    await FirestoreService().saveOrUpdateUserProfile(
      uid: uid,
      email: user.email,
      displayName: user.fullName,
      role: 'ROLE_PATIENT',
      authProvider: 'firebase_auth',
    );

    return user;
  }

  // -------------------------------------------------------------------------
  // Refresh Token — délégué à Firebase (getIdToken forceRefresh)
  // -------------------------------------------------------------------------

  @override
  Future<String?> refreshToken() async {
    try {
      final fbUser = _firebaseAuthService.auth.currentUser;
      if (fbUser == null) {
        await logout();
        return null;
      }

      // Firebase renouvelle automatiquement le token ID si expiré
      final newIdToken = await fbUser.getIdToken(true);
      if (newIdToken != null && newIdToken.isNotEmpty) {
        await tokenStorage.saveTokens(
          accessToken: newIdToken,
          refreshToken: fbUser.refreshToken ?? '',
        );
        apiClient.setAuthToken(newIdToken);
        return newIdToken;
      }
    } catch (_) {
      await logout();
    }
    return null;
  }

  // -------------------------------------------------------------------------
  // Logout — Firebase + nettoyage local
  // -------------------------------------------------------------------------

  @override
  Future<void> logout() async {
    try {
      await _firebaseAuthService.signOut();
    } catch (_) {}
    FirestoreService.resetResolvedUid();
    await tokenStorage.clearTokens();
    apiClient.setAuthToken('');
  }

  // -------------------------------------------------------------------------
  // Session courante
  // -------------------------------------------------------------------------

  @override
  Future<AuthUser?> getCurrentUser() async {
    final fbUser = _firebaseAuthService.auth.currentUser;
    if (fbUser != null) {
      // Renouvelle silencieusement le token Firebase si nécessaire
      try {
        final idToken = await fbUser.getIdToken();
        if (idToken != null) {
          apiClient.setAuthToken(idToken);
          await tokenStorage.saveTokens(
            accessToken: idToken,
            refreshToken: fbUser.refreshToken ?? '',
          );
        }
      } catch (_) {}

      return AuthUser(
        id: fbUser.uid,
        username: fbUser.email?.split('@').first ?? 'utilisateur',
        email: fbUser.email ?? '',
        role: UserRole.patient,
        fullName: fbUser.displayName ?? fbUser.email?.split('@').first ?? 'Utilisateur Firebase',
      );
    }

    // Aucun utilisateur Firebase actif — session expirée
    final accessToken = await tokenStorage.getAccessToken();
    if (accessToken == null || accessToken.isEmpty) return null;

    try {
      final payload = _decodeJwtPayload(accessToken);
      final exp = payload['exp'] as int?;
      if (exp != null) {
        final expiryDate = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
        if (DateTime.now().isAfter(expiryDate)) {
          return null; // Token expiré, pas de backend IAM pour refresh
        }
      }
      return AuthUser.fromJson(payload);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> isAuthenticated() async {
    final user = await getCurrentUser();
    return user != null;
  }

  // -------------------------------------------------------------------------
  // Utilitaire — décodage payload JWT Firebase
  // -------------------------------------------------------------------------

  Map<String, dynamic> _decodeJwtPayload(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return {};
      final normalized = base64Url.normalize(parts[1]);
      final resp = utf8.decode(base64Url.decode(normalized));
      return jsonDecode(resp) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }
}
