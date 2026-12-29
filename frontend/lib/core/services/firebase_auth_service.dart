import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_links/app_links.dart';
import '../platform/desktop_capabilities.dart';

class FirebaseAuthService {
  static const String _keyPendingEmail = 'pending_email_link_auth';
  static final FirebaseAuthService _instance = FirebaseAuthService._internal();

  factory FirebaseAuthService() => _instance;
  FirebaseAuthService._internal();

  AppLinks? _appLinks;

  bool get isFirebaseInitialized => Firebase.apps.isNotEmpty;

  FirebaseAuth get auth => FirebaseAuth.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  User? get currentUserOrNull =>
      isFirebaseInitialized ? FirebaseAuth.instance.currentUser : null;

  /// Création de compte Firebase avec e-mail et mot de passe
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      debugPrint('AUTH_LOG: Compte Firebase créé avec succès pour: ${credential.user?.email}');
      return credential;
    } catch (e) {
      debugPrint('AUTH_LOG: Erreur lors de la création de compte Firebase: $e');
      rethrow;
    }
  }

  /// Connexion Firebase avec e-mail et mot de passe
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      debugPrint('AUTH_LOG: Connexion Email/Password réussie pour: ${credential.user?.email}');
      return credential;
    } catch (e) {
      debugPrint('AUTH_LOG: Erreur lors de la connexion Firebase Email/Password: $e');
      rethrow;
    }
  }

  /// Construit les ActionCodeSettings recommandés par Firebase Authentication
  ActionCodeSettings getActionCodeSettings({
    String redirectUrl = 'https://caredrive-ai.firebaseapp.com/finishSignUp',
    String packageName = 'com.example.caredrive_ai',
  }) {
    return ActionCodeSettings(
      url: redirectUrl,
      handleCodeInApp: true,
      androidPackageName: packageName,
      androidInstallApp: true,
      androidMinimumVersion: '12',
    );
  }

  /// 1. Demande l'adresse e-mail et envoie le lien d'authentification sans mot de passe
  Future<void> sendSignInLinkToEmail(String email) async {
    try {
      final settings = getActionCodeSettings();
      await _auth.sendSignInLinkToEmail(
        email: email,
        actionCodeSettings: settings,
      );

      // Sauvegarder l'adresse e-mail localement (SharedPreferences)
      // pour pouvoir finaliser la connexion sur le même appareil sans ré-injection de session
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyPendingEmail, email);

      debugPrint('AUTH_LOG: Lien d\'authentification envoyé à $email');
    } catch (e) {
      debugPrint('AUTH_LOG: Erreur lors de l\'envoi du lien e-mail: $e');
      rethrow;
    }
  }

  /// Récupère l'adresse e-mail stockée localement
  Future<String?> getPendingEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyPendingEmail);
  }

  /// Efface l'adresse e-mail stockée après la connexion
  Future<void> clearPendingEmail() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyPendingEmail);
  }

  /// 2. Confirme si l'URL reçue est un lien de connexion e-mail Firebase
  bool isSignInWithEmailLink(String link) {
    return _auth.isSignInWithEmailLink(link);
  }

  /// 3. Finalise la connexion avec le lien envoyé par e-mail
  Future<UserCredential> signInWithEmailLink({
    required String emailLink,
    String? email,
  }) async {
    try {
      String? targetEmail = email;
      
      // Si l'e-mail n'est pas fourni en paramètre, le récupérer depuis le stockage local
      targetEmail ??= await getPendingEmail();

      if (targetEmail == null || targetEmail.isEmpty) {
        throw Exception(
          'Veuillez fournir votre adresse e-mail pour confirmer la connexion par lien.',
        );
      }

      final credential = await _auth.signInWithEmailLink(
        email: targetEmail,
        emailLink: emailLink,
      );

      // Effacer l'e-mail temporaire une fois la connexion réussie
      await clearPendingEmail();

      debugPrint('AUTH_LOG: Connexion réussie via lien e-mail pour: ${credential.user?.email}');
      return credential;
    } catch (e) {
      debugPrint('AUTH_LOG: Erreur lors de la finalisation de connexion par lien: $e');
      rethrow;
    }
  }

  /// Écoute les liens profonds entrants (Deep Links / App Links) lors de l'ouverture de l'application
  void initializeLinkListener(Function(String link) onLinkReceived) {
    if (!isFirebaseInitialized) return;
    try {
      final links = _appLinks ??= AppLinks();
      // Écouter les liens durant la session
      links.stringLinkStream.listen(
        (String link) {
          if (isSignInWithEmailLink(link)) {
            onLinkReceived(link);
          }
        },
        onError: (Object e) {
          debugPrint('AUTH_LOG: Deep link stream error ignored: $e');
        },
      );

      // Vérifier si l'app a été démarrée à partir d'un lien profond
      links.getInitialLinkString().then((link) {
        if (link != null && isSignInWithEmailLink(link)) {
          onLinkReceived(link);
        }
      }).catchError((Object e) {
        debugPrint('AUTH_LOG: Initial deep link ignored: $e');
      });
    } catch (e) {
      debugPrint('AUTH_LOG: AppLinks unavailable on this platform: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // AUTHENTIFICATION PAR NUMÉRO DE TÉLÉPHONE (SMS OTP)
  // ---------------------------------------------------------------------------

  /// Envoie un SMS de vérification à un numéro de téléphone Android
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    required void Function(UserCredential credential) onVerificationCompleted,
    required void Function(FirebaseAuthException error) onVerificationFailed,
    required void Function(String verificationId) onCodeAutoRetrievalTimeout,
    int? forceResendingToken,
  }) async {
    if (!DesktopCapabilities.supportsPhoneOtp) {
      onVerificationFailed(
        FirebaseAuthException(
          code: 'operation-not-allowed',
          message:
              'La connexion par SMS OTP n\'est pas disponible sur Desktop. Utilisez l\'e-mail et le mot de passe.',
        ),
      );
      return;
    }
    try {
      // Définir la langue en français pour les SMS de validation
      await _auth.setLanguageCode('fr');

      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: const Duration(seconds: 60),
        forceResendingToken: forceResendingToken,
        verificationCompleted: (PhoneAuthCredential credential) async {
          debugPrint('AUTH_LOG: Vérification instantanée/auto-récupération SMS réussie');
          try {
            final userCred = await _auth.signInWithCredential(credential);
            onVerificationCompleted(userCred);
          } catch (e) {
            debugPrint('AUTH_LOG: Erreur lors de la connexion automatique par credential: $e');
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          debugPrint('AUTH_LOG: Échec de la vérification par numéro de téléphone: ${e.message}');
          onVerificationFailed(e);
        },
        codeSent: (String verificationId, int? resendToken) {
          debugPrint('AUTH_LOG: Code SMS envoyé avec succès. verificationId: $verificationId');
          onCodeSent(verificationId, resendToken);
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          debugPrint('AUTH_LOG: Délai d\'attente auto-récupération expiré: $verificationId');
          onCodeAutoRetrievalTimeout(verificationId);
        },
      );
    } catch (e) {
      debugPrint('AUTH_LOG: Erreur globale verifyPhoneNumber: $e');
      rethrow;
    }
  }

  /// Finalise l'authentification avec le code OTP SMS à 6 chiffres saisi par l'utilisateur
  Future<UserCredential> signInWithPhoneCode({
    required String verificationId,
    required String smsCode,
  }) async {
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      debugPrint('AUTH_LOG: Connexion réussie par SMS OTP pour: ${userCredential.user?.phoneNumber}');
      return userCredential;
    } catch (e) {
      debugPrint('AUTH_LOG: Erreur lors de la validation du code SMS OTP: $e');
      rethrow;
    }
  }

  /// Authentification via Google (Google Sign-In natif Android/iOS)
  ///
  /// Sur certains appareils / ROM / OEM sans services Google Play compatibles,
  /// la couche Google peut produire des erreurs Phenotype / DEVELOPER_ERROR.
  /// On les traite comme un échec non bloquant pour garder l'application utilisable.
  Future<UserCredential?> signInWithGoogle() async {
    if (!DesktopCapabilities.supportsGoogleSignIn) {
      debugPrint(
        'AUTH_LOG: Google Sign-In natif non supporté sur cette plateforme Desktop (Windows/Linux).',
      );
      return null;
    }
    try {
      if (kIsWeb) {
        final GoogleAuthProvider googleProvider = GoogleAuthProvider();
        googleProvider.addScope('email');
        googleProvider.addScope('profile');
        return await _auth.signInWithPopup(googleProvider);
      }

      // Initialisation du SDK natif GoogleSignIn
      final GoogleSignIn googleSignIn = GoogleSignIn();
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

      if (googleUser == null) {
        debugPrint('AUTH_LOG: Annulation de la sélection de compte Google');
        return null;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      debugPrint('AUTH_LOG: Connexion Google native réussie pour: ${userCredential.user?.email}');
      return userCredential;
    } on PlatformException catch (e) {
      final message = e.message?.toLowerCase() ?? e.toString().toLowerCase();
      final isUnsupportedGoogleServices = message.contains('play services') ||
          message.contains('phenotype') ||
          message.contains('developer_error') ||
          message.contains('unknown calling package name') ||
          message.contains('google api') ||
          message.contains('api is not available');

      if (isUnsupportedGoogleServices) {
        debugPrint('AUTH_LOG: Google Sign-In ignoré sur cet appareil incompatible: $e');
        return null;
      }

      debugPrint('AUTH_LOG: Erreur Google Sign-In (PlatformException): $e');
      rethrow;
    } catch (e) {
      final message = e.toString().toLowerCase();
      final isUnsupportedGoogleServices = message.contains('play services') ||
          message.contains('phenotype') ||
          message.contains('developer_error') ||
          message.contains('unknown calling package name') ||
          message.contains('google api') ||
          message.contains('api is not available');

      if (isUnsupportedGoogleServices) {
        debugPrint('AUTH_LOG: Google Sign-In ignoré sur cet appareil incompatible: $e');
        return null;
      }

      debugPrint('AUTH_LOG: Erreur lors de la connexion native avec Google: $e');
      rethrow;
    }
  }

  /// Déconnexion utilisateur Firebase
  Future<void> signOut() async {
    if (!isFirebaseInitialized) return;
    await _auth.signOut();
  }
}
