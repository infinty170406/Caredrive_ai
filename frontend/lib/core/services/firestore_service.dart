import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../features/profile/domain/entities/user_profile.dart';
import '../../features/vision_test/domain/entities/driver_candidate.dart';

class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();
  factory FirestoreService() => _instance;
  FirestoreService._internal();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// Invalide les caches de session
  static void resetResolvedUid() {}

  /// Génère un hash anonymisé SHA-256 à partir d'un e-mail
  static String hashEmail(String email) {
    final clean = email.toLowerCase().trim();
    if (clean.isEmpty) return 'anonymous_user';
    final bytes = utf8.encode(clean);
    return sha256.convert(bytes).toString();
  }

  /// Getter pour l'UID courant de l'utilisateur authentifié
  String get currentUid {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.uid.isNotEmpty) {
      return user.uid;
    }
    return 'guest_user';
  }

  /// Recherche un document utilisateur existant par son e-mail dans Firestore
  static Future<String?> findUidByEmail(String email) async {
    if (email.isEmpty) return null;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .where('email', isEqualTo: email.toLowerCase().trim())
          .limit(1)
          .get();

      if (snap.docs.isNotEmpty) {
        return snap.docs.first.id;
      }
    } catch (e) {
      debugPrint('FIRESTORE_LOG: Erreur recherche UID par email: $e');
    }
    return null;
  }

  /// Crée ou met à jour le document profil utilisateur dans la collection `users`
  Future<void> saveOrUpdateUserProfile({
    required String uid,
    required String email,
    String? phoneNumber,
    String? displayName,
    int? age,
    DateTime? birthDate,
    String? gender,
    String? profession,
    String? photoUrl,
    String role = 'ROLE_PATIENT',
    String authProvider = 'firebase_auth',
  }) async {
    try {
      final cleanEmail = email.toLowerCase().trim();

      String effectiveDocId = uid;
      if (effectiveDocId == 'guest_user' || effectiveDocId.isEmpty) {
        final existingUid = await findUidByEmail(cleanEmail);
        if (existingUid != null && existingUid.isNotEmpty) {
          effectiveDocId = existingUid;
        } else {
          effectiveDocId = hashEmail(cleanEmail);
        }
      }

      final userDocRef = _db.collection('users').doc(effectiveDocId);
      final docSnap = await userDocRef.get();

      final dataToSave = <String, dynamic>{
        'uid': effectiveDocId,
        'email': cleanEmail,
        if (phoneNumber != null && phoneNumber.isNotEmpty) 'phoneNumber': phoneNumber,
        if (displayName != null && displayName.isNotEmpty) 'displayName': displayName,
        if (displayName != null && displayName.isNotEmpty) 'name': displayName,
        if (age != null) 'age': age,
        if (birthDate != null) 'birth_date': birthDate.toIso8601String().split('T').first,
        if (gender != null) 'gender': gender,
        if (profession != null) 'profession': profession,
        if (photoUrl != null && photoUrl.isNotEmpty) 'photo_url': photoUrl,
        'role': role,
        'authProvider': authProvider,
        'lastLoginAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (!docSnap.exists) {
        dataToSave['createdAt'] = FieldValue.serverTimestamp();
        await userDocRef.set(dataToSave);
        debugPrint('FIRESTORE_LOG: Nouveau document utilisateur créé dans `users/$effectiveDocId` ($cleanEmail)');
      } else {
        await userDocRef.set(dataToSave, SetOptions(merge: true));
        debugPrint('FIRESTORE_LOG: Document utilisateur mis à jour dans `users/$effectiveDocId` ($cleanEmail)');
      }
    } catch (e) {
      debugPrint('FIRESTORE_LOG: Erreur lors de l\'enregistrement Firestore: $e');
    }
  }

  /// Récupère les données du document utilisateur depuis Firestore
  Future<Map<String, dynamic>?> getUserProfile(String uid) async {
    try {
      final docSnap = await _db.collection('users').doc(uid).get();
      if (docSnap.exists) {
        return docSnap.data();
      }
    } catch (e) {
      debugPrint('FIRESTORE_LOG: Erreur lors de la récupération du profil `users/$uid`: $e');
    }
    return null;
  }

  /// Charge le profil utilisateur depuis Firestore, ou en crée un nouveau si inexistant
  Future<UserProfile> loadOrCreateUserProfile({
    required String uid,
    required String email,
    String? fallbackName,
    String? fallbackPhotoUrl,
    String authProvider = 'firebase_auth',
  }) async {
    final cleanEmail = email.toLowerCase().trim();

    // 1. Chercher si un document existe déjà avec cet e-mail
    final existingUid = await findUidByEmail(cleanEmail);
    final effectiveUid = (existingUid != null && existingUid.isNotEmpty)
        ? existingUid
        : (uid != 'guest_user' && uid.isNotEmpty ? uid : hashEmail(cleanEmail));

    // 2. Charger le document Firestore
    final data = await getUserProfile(effectiveUid);

    if (data != null && data.isNotEmpty) {
      final name = data['name'] as String? ?? data['displayName'] as String? ?? fallbackName ?? cleanEmail.split('@').first;
      final age = data['age'] as int? ?? 30;
      final birthStr = data['birth_date'] as String? ?? data['birthDate'] as String?;
      final parsedBirthDate = birthStr != null ? DateTime.tryParse(birthStr) : null;
      final genderStr = data['gender'] as String?;
      final professionStr = data['profession'] as String?;
      final photoUrl = data['photo_url'] as String? ?? data['photoUrl'] as String? ?? fallbackPhotoUrl;

      debugPrint('FIRESTORE_LOG: Profil extrait de `users/$effectiveUid` pour $cleanEmail ($name)');

      return UserProfile(
        name: name,
        age: age,
        birthDate: parsedBirthDate,
        gender: Gender.values.firstWhere((g) => g.name == genderStr, orElse: () => Gender.homme),
        profession: Profession.values.firstWhere((p) => p.name == professionStr, orElse: () => Profession.taxi),
        photoUrl: photoUrl,
        email: cleanEmail,
      );
    }

    // 3. Si aucun document n'existe, créer un nouveau profil par défaut dans Firestore
    final newName = fallbackName ?? cleanEmail.split('@').first;
    final newProfile = UserProfile(
      name: newName,
      age: 30,
      gender: Gender.homme,
      profession: Profession.taxi,
      email: cleanEmail,
      photoUrl: fallbackPhotoUrl,
    );

    await saveOrUpdateUserProfile(
      uid: effectiveUid,
      email: cleanEmail,
      displayName: newName,
      age: newProfile.age,
      gender: newProfile.gender.name,
      profession: newProfile.profession.name,
      photoUrl: fallbackPhotoUrl,
      authProvider: authProvider,
    );

    return newProfile;
  }

  /// Sauvegarde les informations du candidat conducteur dans la sous-collection `users/{uid}/driver_profile/data`
  Future<void> saveOrUpdateDriverCandidate({
    required String uid,
    required DriverCandidate candidate,
  }) async {
    try {
      String effectiveUid = uid;
      if (effectiveUid == 'guest_user' || effectiveUid.isEmpty) {
        effectiveUid = currentUid;
      }
      if (effectiveUid == 'guest_user' || effectiveUid.isEmpty) return;

      final docRef = _db
          .collection('users')
          .doc(effectiveUid)
          .collection('driver_profile')
          .doc('default');

      final data = candidate.toJson();
      data['updatedAt'] = FieldValue.serverTimestamp();

      await docRef.set(data, SetOptions(merge: true));
      debugPrint('FIRESTORE_LOG: Données conducteur enregistrées dans `users/$effectiveUid/driver_profile/default`');
    } catch (e) {
      debugPrint('FIRESTORE_LOG: Erreur lors de la sauvegarde du conducteur Firestore: $e');
    }
  }

  /// Récupère les données du candidat conducteur depuis la sous-collection Firestore `users/{uid}/driver_profile/data`
  Future<DriverCandidate?> getDriverCandidate(String uid) async {
    try {
      String effectiveUid = uid;
      if (effectiveUid == 'guest_user' || effectiveUid.isEmpty) {
        effectiveUid = currentUid;
      }
      if (effectiveUid == 'guest_user' || effectiveUid.isEmpty) return null;

      final docSnap = await _db
          .collection('users')
          .doc(effectiveUid)
          .collection('driver_profile')
          .doc('default')
          .get();

      if (docSnap.exists && docSnap.data() != null) {
        final data = docSnap.data()!;
        debugPrint('FIRESTORE_LOG: Candidat conducteur trouvé dans `users/$effectiveUid/driver_profile/default`');
        return DriverCandidate.fromJson(data);
      }
    } catch (e) {
      debugPrint('FIRESTORE_LOG: Erreur lors de la lecture du profil conducteur `users/$uid/driver_profile`: $e');
    }
    return null;
  }
}
