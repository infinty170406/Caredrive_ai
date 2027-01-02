import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../config/admin_config.dart';
import '../../features/profile/domain/entities/user_profile.dart';
import '../../features/vision_test/domain/entities/driver_candidate.dart';
import '../../features/vision_test/domain/entities/test_entities.dart';
import '../../features/vision_test/domain/services/scoring_engine.dart';

class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();
  factory FirestoreService() => _instance;
  FirestoreService._internal();

  bool get isAvailable => Firebase.apps.isNotEmpty;

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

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
    if (!isAvailable) return 'guest_user';
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.uid.isNotEmpty) {
      return user.uid;
    }
    return 'guest_user';
  }

  /// Recherche un document utilisateur existant par son e-mail dans Firestore
  static Future<String?> findUidByEmail(String email) async {
    if (email.isEmpty || Firebase.apps.isEmpty) return null;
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
    if (!isAvailable) return;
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
    if (!isAvailable) return null;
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
      final storedRole = data['role'] as String?;
      final resolvedRole = AdminConfig.isAdminAccount(email: cleanEmail, role: storedRole)
          ? 'ROLE_ADMIN'
          : (storedRole != null && storedRole.isNotEmpty ? storedRole : 'ROLE_PATIENT');

      debugPrint('FIRESTORE_LOG: Profil extrait de `users/$effectiveUid` pour $cleanEmail ($name, role=$resolvedRole)');

      return UserProfile(
        name: name,
        age: age,
        birthDate: parsedBirthDate,
        gender: Gender.values.firstWhere((g) => g.name == genderStr, orElse: () => Gender.homme),
        profession: Profession.values.firstWhere((p) => p.name == professionStr, orElse: () => Profession.taxi),
        photoUrl: photoUrl,
        email: cleanEmail,
        role: resolvedRole,
      );
    }

    // 3. Si aucun document n'existe, créer un nouveau profil par défaut dans Firestore
    final newName = fallbackName ?? cleanEmail.split('@').first;
    final defaultRole = AdminConfig.isAdminAccount(email: cleanEmail)
        ? 'ROLE_ADMIN'
        : 'ROLE_PATIENT';
    final newProfile = UserProfile(
      name: newName,
      age: 30,
      gender: Gender.homme,
      profession: Profession.taxi,
      email: cleanEmail,
      photoUrl: fallbackPhotoUrl,
      role: defaultRole,
    );

    await saveOrUpdateUserProfile(
      uid: effectiveUid,
      email: cleanEmail,
      displayName: newName,
      age: newProfile.age,
      gender: newProfile.gender.name,
      profession: newProfile.profession.name,
      photoUrl: fallbackPhotoUrl,
      role: defaultRole,
      authProvider: authProvider,
    );

    return newProfile;
  }

  /// Sauvegarde les informations du candidat conducteur dans la sous-collection `users/{uid}/driver_profile/data`
  Future<void> saveOrUpdateDriverCandidate({
    required String uid,
    required DriverCandidate candidate,
  }) async {
    if (!isAvailable) return;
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
    if (!isAvailable) return null;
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
          .get()
          .timeout(const Duration(seconds: 5));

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

  /// Sauvegarde complète d'une session de dépistage visuel et du rapport IA dans Firebase Firestore
  Future<void> saveScreeningSession({
    required String sessionId,
    required DriverCandidate candidate,
    required TestSession session,
    required AptitudeVerdict verdict,
    String? userEmail,
    Map<String, dynamic>? aiReportData,
  }) async {
    if (!isAvailable) return;
    try {
      final uid = currentUid;
      final effectiveEmail = (userEmail != null && userEmail.isNotEmpty)
          ? userEmail
          : (_auth.currentUser?.email ?? '');

      final sessionRef = _db.collection('screenings').doc(sessionId);

      final data = <String, dynamic>{
        'id': sessionId,
        'uid': uid,
        'userEmail': effectiveEmail,
        'candidateName': candidate.fullName.isNotEmpty ? candidate.fullName : 'Candidat',
        'licenseClass': candidate.licenseClassTargeted.code,
        'candidate': candidate.toJson(),
        'scoreOD': session.scoreOD,
        'scoreOG': session.scoreOG,
        'overallScore': session.overallScore,
        'aptitudeStatus': verdict.status.name,
        'statusLabel': verdict.statusLabel(),
        'cheatWarningsTriggered': session.cheatWarningsTriggered,
        'glareScore': session.glareScore,
        'colorVisionCorrect': session.colorVisionCorrectCount,
        'meanRecoveryTimeSeconds': session.meanRecoveryTimeSeconds,
        'createdAt': FieldValue.serverTimestamp(),
        'sessionData': {
          'letterSequenceOD': session.letterSequenceOD,
          'letterSequenceOG': session.letterSequenceOG,
          'letterTestsOD': session.letterTestsOD.map((e) => e.toJson()).toList(),
          'letterTestsOG': session.letterTestsOG.map((e) => e.toJson()).toList(),
          'colorVisionResults': session.colorVisionResults.map((e) => e.toJson()).toList(),
        },
        'verdictData': {
          'status': verdict.status.name,
          'needsCorrection': verdict.needsCorrection,
          'items': verdict.items.map((i) => i.toJson()).toList(),
        },
      };

      if (aiReportData != null) {
        data['aiReport'] = aiReportData;
      }

      await sessionRef.set(data, SetOptions(merge: true));

      if (uid != 'guest_user' && uid.isNotEmpty) {
        await _db
            .collection('users')
            .doc(uid)
            .collection('screenings')
            .doc(sessionId)
            .set(data, SetOptions(merge: true));
      }
      debugPrint('FIRESTORE_LOG: Session de dépistage `$sessionId` synchronisée dans Firebase Firestore');
    } catch (e) {
      debugPrint('FIRESTORE_LOG: Erreur lors de l\'enregistrement de la session dans Firestore: $e');
    }
  }

  /// Récupère une session de dépistage par son ID depuis Firestore
  Future<Map<String, dynamic>?> getScreeningSession(String sessionId) async {
    if (!isAvailable) return null;
    try {
      final docSnap = await _db.collection('screenings').doc(sessionId).get();
      if (docSnap.exists) {
        return docSnap.data();
      }
    } catch (e) {
      debugPrint('FIRESTORE_LOG: Erreur lors de la lecture de la session `$sessionId`: $e');
    }
    return null;
  }

  /// Récupère l'historique des dépistages visuels enregistrés dans Firestore
  Future<List<Map<String, dynamic>>> getScreeningsHistory({String? uid, String? email}) async {
    if (!isAvailable) return [];
    final Map<String, Map<String, dynamic>> resultsMap = {};
    try {
      final targetUid = uid ?? currentUid;
      final effectiveEmail = email ?? _auth.currentUser?.email;

      // 1. Requête par UID dans la collection générale screenings
      if (targetUid.isNotEmpty && targetUid != 'guest_user') {
        try {
          final snap1 = await _db
              .collection('screenings')
              .where('uid', isEqualTo: targetUid)
              .get();
          for (final doc in snap1.docs) {
            final data = doc.data();
            final docId = data['id'] as String? ?? doc.id;
            resultsMap[docId] = data;
          }
        } catch (e) {
          debugPrint('FIRESTORE_LOG: Note query screenings par UID: $e');
        }

        // 2. Requête dans la sous-collection users/{uid}/screenings
        try {
          final snap2 = await _db
              .collection('users')
              .doc(targetUid)
              .collection('screenings')
              .get();
          for (final doc in snap2.docs) {
            final data = doc.data();
            final docId = data['id'] as String? ?? doc.id;
            resultsMap[docId] = data;
          }
        } catch (e) {
          debugPrint('FIRESTORE_LOG: Note query sous-collection screenings: $e');
        }
      }

      // 3. Requête par e-mail si disponible
      if (effectiveEmail != null && effectiveEmail.isNotEmpty) {
        try {
          final snap3 = await _db
              .collection('screenings')
              .where('userEmail', isEqualTo: effectiveEmail)
              .get();
          for (final doc in snap3.docs) {
            final data = doc.data();
            final docId = data['id'] as String? ?? doc.id;
            resultsMap[docId] = data;
          }
        } catch (e) {
          debugPrint('FIRESTORE_LOG: Note query screenings par userEmail: $e');
        }
      }

      final list = resultsMap.values.toList();
      list.sort((a, b) {
        final tA = a['createdAt'];
        final tB = b['createdAt'];
        if (tA is Timestamp && tB is Timestamp) {
          return tB.compareTo(tA);
        }
        return 0;
      });
      debugPrint('FIRESTORE_LOG: ${list.length} sessions récupérées depuis Firestore');
      return list;
    } catch (e) {
      debugPrint('FIRESTORE_LOG: Erreur lors de la récupération de l\'historique: $e');
    }
    return resultsMap.values.toList();
  }
}
