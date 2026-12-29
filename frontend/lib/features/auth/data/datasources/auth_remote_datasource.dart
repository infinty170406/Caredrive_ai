import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// DataSource d'authentification — 100% Firebase Auth.
/// L'identity-service backend a été supprimé : Firebase gère l'authentification
/// et fournit un token JWT (ID Token) injecté dans les appels aux microservices backend.
abstract class AuthRemoteDataSource {
  Future<UserCredential> signInWithEmailAndPassword(String email, String password);
  Future<void> signOut();
  User? get currentUser;
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final FirebaseAuth? _firebaseAuth;

  AuthRemoteDataSourceImpl([this._firebaseAuth]);

  FirebaseAuth? get _effectiveAuth =>
      _firebaseAuth ?? (Firebase.apps.isNotEmpty ? FirebaseAuth.instance : null);

  @override
  Future<UserCredential> signInWithEmailAndPassword(String email, String password) async {
    final auth = _effectiveAuth;
    if (auth == null) {
      throw Exception('Firebase Auth non initialisé sur cette plateforme.');
    }
    try {
      return await auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw Exception('Erreur Firebase Auth (${e.code}): ${e.message}');
    }
  }

  @override
  Future<void> signOut() async {
    final auth = _effectiveAuth;
    if (auth == null) return;
    await auth.signOut();
  }

  @override
  User? get currentUser => _effectiveAuth?.currentUser;
}

/// Provider Firebase Auth DataSource (paresseux et sûr si Firebase n'est pas initialisé)
final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSourceImpl();
});
