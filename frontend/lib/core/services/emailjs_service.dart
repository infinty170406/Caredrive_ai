import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';

class EmailSendResult {
  final bool success;
  final bool isRealEmailSent;
  final String? error;

  const EmailSendResult({
    required this.success,
    required this.isRealEmailSent,
    this.error,
  });
}

class EmailJsService {
  static final EmailJsService _instance = EmailJsService._internal();

  factory EmailJsService() => _instance;
  EmailJsService._internal();

  // Configurable credentials for EmailJS service
  // Service configuration from https://dashboard.emailjs.com/
  String serviceId = 'service_ijtx6p4';
  String templateId = 'template_1l458yd';
  String publicKey = 'ZD4GTfux_fFHzI6-s';

  /// Configuration dynamique des identifiants EmailJS
  void configure({
    required String serviceId,
    required String templateId,
    required String publicKey,
  }) {
    this.serviceId = serviceId;
    this.templateId = templateId;
    this.publicKey = publicKey;
  }

  /// Envoie un code OTP à 6 chiffres par email via l'API REST de EmailJS
  Future<EmailSendResult> sendOtpEmail({
    required String toEmail,
    required String toName,
    required String otpCode,
  }) async {
    debugPrint('AUTH_LOG: [EmailJS] Envoi du code OTP $otpCode à $toEmail...');

    final url = Uri.parse('https://api.emailjs.com/api/v1.0/email/send');
    
    // Liste des identifiants de templates possibles (modèle screenshot 1l4ralj, template_1l4ralj, template_1l458yd)
    final candidateTemplateIds = [
      templateId,
      '1l4ralj',
      'template_1l4ralj',
      if (templateId != 'template_1l458yd') 'template_1l458yd',
    ];

    String? lastError;

    for (final currentTplId in candidateTemplateIds) {
      final payload = {
        'service_id': serviceId,
        'template_id': currentTplId,
        'user_id': publicKey,
        'template_params': {
          'email': toEmail,
          'to_email': toEmail,
          'user_email': toEmail,
          'recipient_email': toEmail,
          'passcode': otpCode,
          'otp_code': otpCode,
          'code': otpCode,
          'time': '15 minutes',
          'to_name': toName,
          'user_name': toName,
          'name': toName,
          'message': 'Votre code de vérification CareDrive est : $otpCode',
        },
      };

      try {
        final httpClient = HttpClient();
        final request = await httpClient.postUrl(url);
        request.headers.set('content-type', 'application/json');
        request.headers.set('accept', 'application/json');
        request.headers.set('origin', 'http://localhost');
        request.add(utf8.encode(jsonEncode(payload)));

        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();

        if (response.statusCode == 200 || response.statusCode == 201) {
          debugPrint('AUTH_LOG: [EmailJS] E-mail OTP envoyé avec succès (Template: $currentTplId) à $toEmail');
          return const EmailSendResult(success: true, isRealEmailSent: true);
        } else {
          lastError = 'HTTP ${response.statusCode}: $responseBody (Template $currentTplId)';
          debugPrint('AUTH_LOG: [EmailJS Info] Échec avec template $currentTplId: $responseBody');
          // Si l'erreur n'est pas 404 (template not found), inutile de tester d'autres templates
          if (!responseBody.contains('not found')) {
            break;
          }
        }
      } catch (e) {
        lastError = e.toString();
        debugPrint('AUTH_LOG: [EmailJS Error] Erreur réseau: $e');
        break;
      }
    }

    debugPrint('AUTH_LOG: [DEV MODE OTP] Code OTP pour $toEmail est: $otpCode (Détail: $lastError)');
    return EmailSendResult(
      success: true,
      isRealEmailSent: false,
      error: lastError,
    );
  }

  /// Envoie une notification de rapport d'examen terminé à l'adresse e-mail Administrateur.
  Future<EmailSendResult> sendAdminReportEmail({
    required String adminEmail,
    required String candidateName,
    required String reportTitle,
    required String verdictStatus,
    required String summaryMessage,
  }) async {
    final cleanAdminEmail = adminEmail.trim();
    if (cleanAdminEmail.isEmpty || !cleanAdminEmail.contains('@')) {
      return const EmailSendResult(
        success: false,
        isRealEmailSent: false,
        error: 'Adresse e-mail administrateur invalide.',
      );
    }

    debugPrint(
      'ADMIN_LOG: [EmailJS] Envoi du rapport "$reportTitle" ($candidateName) à $cleanAdminEmail...',
    );

    final url = Uri.parse('https://api.emailjs.com/api/v1.0/email/send');
    final candidateTemplateIds = [
      templateId,
      '1l4ralj',
      'template_1l4ralj',
      if (templateId != 'template_1l458yd') 'template_1l458yd',
    ];

    String? lastError;

    for (final currentTplId in candidateTemplateIds) {
      final payload = {
        'service_id': serviceId,
        'template_id': currentTplId,
        'user_id': publicKey,
        'template_params': {
          'email': cleanAdminEmail,
          'to_email': cleanAdminEmail,
          'user_email': cleanAdminEmail,
          'recipient_email': cleanAdminEmail,
          'to_name': 'Administrateur CareDrive IA',
          'user_name': candidateName,
          'name': candidateName,
          'passcode': verdictStatus,
          'otp_code': verdictStatus,
          'code': verdictStatus,
          'time': reportTitle,
          'subject': 'CareDrive IA — Nouveau rapport : $candidateName ($verdictStatus)',
          'message': summaryMessage,
        },
      };

      try {
        final httpClient = HttpClient();
        final request = await httpClient.postUrl(url);
        request.headers.set('content-type', 'application/json');
        request.headers.set('accept', 'application/json');
        request.headers.set('origin', 'http://localhost');
        request.add(utf8.encode(jsonEncode(payload)));

        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();

        if (response.statusCode == 200 || response.statusCode == 201) {
          debugPrint(
            'ADMIN_LOG: [EmailJS] Rapport envoyé avec succès à $cleanAdminEmail',
          );
          return const EmailSendResult(success: true, isRealEmailSent: true);
        } else {
          lastError = 'HTTP ${response.statusCode}: $responseBody';
          if (!responseBody.contains('not found')) break;
        }
      } catch (e) {
        lastError = e.toString();
        debugPrint('ADMIN_LOG: [EmailJS Error] $e');
        break;
      }
    }

    return EmailSendResult(
      success: false,
      isRealEmailSent: false,
      error: lastError,
    );
  }
}

