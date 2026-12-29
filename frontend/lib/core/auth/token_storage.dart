import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class TokenStorage {
  Future<void> saveTokens({required String accessToken, required String refreshToken});
  Future<String?> getAccessToken();
  Future<String?> getRefreshToken();
  Future<void> clearTokens();
  Future<bool> hasValidToken();
}

class SecureTokenStorage implements TokenStorage {
  final FlutterSecureStorage _storage;

  static const _keyAccessToken = 'access_token';
  static const _keyRefreshToken = 'refresh_token';
  static const _fallbackPrefix = 'caredrive_fallback_';

  SecureTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
            );

  @override
  Future<void> saveTokens({required String accessToken, required String refreshToken}) async {
    try {
      await _storage.write(key: _keyAccessToken, value: accessToken);
      await _storage.write(key: _keyRefreshToken, value: refreshToken);
    } catch (e) {
      debugPrint('[TokenStorage] Secure storage write fallback: $e');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_fallbackPrefix$_keyAccessToken', accessToken);
      await prefs.setString('$_fallbackPrefix$_keyRefreshToken', refreshToken);
    }
  }

  @override
  Future<String?> getAccessToken() async {
    try {
      final value = await _storage.read(key: _keyAccessToken);
      if (value != null) return value;
    } catch (e) {
      debugPrint('[TokenStorage] Secure storage read fallback: $e');
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('$_fallbackPrefix$_keyAccessToken');
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> getRefreshToken() async {
    try {
      final value = await _storage.read(key: _keyRefreshToken);
      if (value != null) return value;
    } catch (e) {
      debugPrint('[TokenStorage] Secure storage read fallback: $e');
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('$_fallbackPrefix$_keyRefreshToken');
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> clearTokens() async {
    try {
      await _storage.delete(key: _keyAccessToken);
      await _storage.delete(key: _keyRefreshToken);
    } catch (e) {
      debugPrint('[TokenStorage] Secure storage delete fallback: $e');
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('$_fallbackPrefix$_keyAccessToken');
      await prefs.remove('$_fallbackPrefix$_keyRefreshToken');
    } catch (_) {}
  }

  @override
  Future<bool> hasValidToken() async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }
}
