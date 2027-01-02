import 'package:shared_preferences/shared_preferences.dart';

/// Configuration centrale des accès et notifications Administrateur.
///
/// Un utilisateur est reconnu comme Administrateur s'il possède :
/// - `role == 'ROLE_ADMIN'` (ou `'ADMIN'`) dans Firestore `users/{uid}`, OU
/// - une adresse e-mail figurant dans la liste des administrateurs autorisés
///   (extensible via `--dart-define=ADMIN_EMAILS=admin1@...,admin2@...`).
class AdminConfig {
  AdminConfig._();

  static const String _prefAdminNotificationEmail = 'caredrive_admin_notification_email';
  static const String _prefExtraAdminEmails = 'caredrive_extra_admin_emails';

  /// E-mails administrateurs par défaut (modifiable via `--dart-define=ADMIN_EMAILS=...`).
  static const String _compileTimeAdminEmails =
      String.fromEnvironment('ADMIN_EMAILS', defaultValue: 'admin@caredrive.cm');

  /// E-mail de réception par défaut des rapports transmis à l'administrateur.
  static const String defaultNotificationEmail = String.fromEnvironment(
    'ADMIN_NOTIFICATION_EMAIL',
    defaultValue: 'admin@caredrive.cm',
  );

  static Set<String> get builtInAdminEmails {
    return _compileTimeAdminEmails
        .split(',')
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toSet();
  }

  /// Vérifie de façon synchrone si une adresse e-mail ou un rôle correspond à un Admin.
  static bool isAdminAccount({String? email, String? role}) {
    if (role != null && role.toUpperCase().contains('ADMIN')) {
      return true;
    }
    final cleanEmail = email?.trim().toLowerCase() ?? '';
    if (cleanEmail.isEmpty) return false;
    return builtInAdminEmails.contains(cleanEmail);
  }

  /// Vérifie aussi les e-mails admin ajoutés localement par un administrateur.
  static Future<bool> isAdminAccountAsync({String? email, String? role}) async {
    if (isAdminAccount(email: email, role: role)) return true;
    final cleanEmail = email?.trim().toLowerCase() ?? '';
    if (cleanEmail.isEmpty) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      final extras = prefs.getStringList(_prefExtraAdminEmails) ?? const [];
      return extras.any((e) => e.trim().toLowerCase() == cleanEmail);
    } catch (_) {
      return false;
    }
  }

  static Future<String> getNotificationEmail() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefAdminNotificationEmail)?.trim();
      if (saved != null && saved.isNotEmpty) return saved;
    } catch (_) {}
    return defaultNotificationEmail;
  }

  static Future<void> setNotificationEmail(String email) async {
    final clean = email.trim();
    if (clean.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefAdminNotificationEmail, clean);
  }

  static Future<List<String>> getExtraAdminEmails() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getStringList(_prefExtraAdminEmails) ?? const [];
    } catch (_) {
      return const [];
    }
  }

  static Future<void> addExtraAdminEmail(String email) async {
    final clean = email.trim().toLowerCase();
    if (clean.isEmpty || !clean.contains('@')) return;
    final prefs = await SharedPreferences.getInstance();
    final current = Set<String>.from(
      prefs.getStringList(_prefExtraAdminEmails) ?? const [],
    );
    current.add(clean);
    await prefs.setStringList(_prefExtraAdminEmails, current.toList());
  }
}
