import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Options Firebase pour les builds Desktop (Windows / macOS) et Web,
/// injectables au moment du build via `--dart-define` (ex. GitHub Actions CI) :
///
/// ```bash
/// flutter build windows --release \
///   --dart-define=FIREBASE_API_KEY=... \
///   --dart-define=FIREBASE_APP_ID=... \
///   --dart-define=FIREBASE_MESSAGING_SENDER_ID=... \
///   --dart-define=FIREBASE_PROJECT_ID=... \
///   --dart-define=FIREBASE_AUTH_DOMAIN=... \
///   --dart-define=FIREBASE_STORAGE_BUCKET=...
/// ```
///
/// Vous pouvez également exécuter `flutterfire configure --platforms=android,ios,web,windows`
/// et remplacer cet appel par `DefaultFirebaseOptions.currentPlatform`.
class FirebaseDesktopOptions {
  FirebaseDesktopOptions._();

  static const String _apiKey = String.fromEnvironment(
    'FIREBASE_API_KEY',
    defaultValue: 'AIzaSyDta9BhAgSrFbPd5ZH2Uy0y0EI-qwMO6oI',
  );
  static const String _appId = String.fromEnvironment(
    'FIREBASE_APP_ID',
    defaultValue: '1:230571514642:android:6e29cd6bce4c6ff05cf1cb',
  );
  static const String _messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
    defaultValue: '230571514642',
  );
  static const String _projectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
    defaultValue: 'caredrive-ia',
  );
  static const String _authDomain = String.fromEnvironment(
    'FIREBASE_AUTH_DOMAIN',
    defaultValue: 'caredrive-ia.firebaseapp.com',
  );
  static const String _storageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
    defaultValue: 'caredrive-ia.firebasestorage.app',
  );

  static bool get hasCompileTimeOptions =>
      _apiKey.isNotEmpty &&
      _appId.isNotEmpty &&
      _messagingSenderId.isNotEmpty &&
      _projectId.isNotEmpty;

  /// Retourne des [FirebaseOptions] explicites si fournies via `--dart-define`,
  /// ou `null` pour laisser les plateformes natives mobiles utiliser
  /// `google-services.json` / `GoogleService-Info.plist`.
  static FirebaseOptions? get currentPlatformOrNull {
    if (!hasCompileTimeOptions) {
      return null;
    }

    if (kIsWeb ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      return FirebaseOptions(
        apiKey: _apiKey,
        appId: _appId,
        messagingSenderId: _messagingSenderId,
        projectId: _projectId,
        authDomain: _authDomain.isNotEmpty ? _authDomain : null,
        storageBucket: _storageBucket.isNotEmpty ? _storageBucket : null,
      );
    }

    return null;
  }
}
