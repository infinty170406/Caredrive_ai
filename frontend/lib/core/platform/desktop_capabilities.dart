import 'package:flutter/foundation.dart';

/// Capacités matérielles et SDK selon la plateforme courante.
///
/// Utilise [kIsWeb] et [defaultTargetPlatform] afin de rester 100 % compatible
/// avec Web, Windows, macOS, Linux, Android, iOS et les tests unitaires.
class DesktopCapabilities {
  DesktopCapabilities._();

  static bool get isWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  static bool get isMacOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  static bool get isLinux =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;

  static bool get isDesktop => isWindows || isMacOS || isLinux;

  static bool get isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// `google_sign_in` n'a pas d'implémentation native sur Windows ni Linux.
  static bool get supportsGoogleSignIn => kIsWeb || isMobile || isMacOS;

  /// L'authentification SMS OTP Firebase est conçue pour Android / iOS.
  static bool get supportsPhoneOtp => isMobile;

  /// `permission_handler` est disponible sur Android, iOS et Windows (pas macOS/Linux).
  static bool get supportsPermissionHandler => isMobile || isWindows;

  /// `speech_to_text` natif n'est pas disponible sur Linux.
  static bool get supportsNativeSpeechToText =>
      kIsWeb || isMobile || isMacOS || isWindows;

  /// Les plugins natifs Firebase (`firebase_core`, `firebase_auth`, `cloud_firestore`)
  /// ne sont pas disponibles sur Linux natif.
  static bool get supportsNativeFirebase =>
      kIsWeb || isMobile || isMacOS || isWindows;

  /// `screen_brightness` n'est pas supporté sur Linux ni Web.
  static bool get supportsHardwareBrightness => isMobile || isMacOS || isWindows;

  /// `flutter_tts` n'a pas d'implémentation native sur Linux.
  static bool get supportsNativeTts => !isLinux;

  /// Diagonale écran estimée par défaut avant étalonnage matériel :
  /// 15,6" pour un PC portable / desktop, 6,1" pour un smartphone.
  static double get defaultScreenDiagonalInches =>
      (isDesktop || kIsWeb) ? 15.6 : 6.1;

  /// Distance de travail nominale par défaut (cm) :
  /// 60 cm devant un écran PC vs 40 cm sur smartphone.
  static double get defaultWorkingDistanceCm =>
      (isDesktop || kIsWeb) ? 60.0 : 40.0;
}
