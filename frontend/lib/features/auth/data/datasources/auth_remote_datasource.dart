import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/backend_api_client.dart';

/// L'interface de la DataSource d'authentification IAM Keycloak / Gateway Backend
abstract class AuthRemoteDataSource {
  Future<Map<String, dynamic>> signInWithEmail(String email, String password);
  Future<void> signOut();
}

/// L'implémentation de la DataSource d'authentification via l'API Gateway Kong/Keycloak
class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final BackendApiClient _apiClient;

  AuthRemoteDataSourceImpl(this._apiClient);

  @override
  Future<Map<String, dynamic>> signInWithEmail(String email, String password) async {
    try {
      final response = await _apiClient.login(email, password);
      return response;
    } catch (e) {
      throw Exception('Erreur de connexion IAM: $e');
    }
  }

  @override
  Future<void> signOut() async {
    // Déconnexion de la session locale et IAM
  }
}

/// Provider pour injecter la DataSource IAM
final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  final apiClient = ref.watch(backendApiClientProvider);
  return AuthRemoteDataSourceImpl(apiClient);
});
