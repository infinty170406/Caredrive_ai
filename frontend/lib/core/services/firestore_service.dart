import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../config/admin_config.dart';
import 'firestore_rest_client.dart';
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

  /// Recherche tous les documents `users` correspondant à un e-mail,
  /// via le SDK Firebase natif ou le client REST (Linux Desktop).
  static Future<List<Map<String, dynamic>>> _findAllUserDocsByEmail(
    String email,
  ) async {
    final cleanEmail = email.toLowerCase().trim();
    if (cleanEmail.isEmpty) return const [];

    if (Firebase.apps.isNotEmpty) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .where('email', isEqualTo: cleanEmail)
            .get()
            .timeout(const Duration(seconds: 4));
        return snap.docs
            .map((d) => <String, dynamic>{...d.data(), '_docId': d.id})
            .toList();
      } catch (e) {
        debugPrint('FIRESTORE_LOG: Erreur recherche users par email (SDK): $e');
      }
    }

    // Fallback REST API (Linux Desktop ou plateforme sans SDK natif)
    return FirestoreRestClient().queryUsersByEmail(cleanEmail);
  }

  static String? _extractRoleStatic(Map<String, dynamic>? data) {
    if (data == null) return null;
    if (data['isAdmin'] == true || data['is_admin'] == true) {
      return 'ROLE_ADMIN';
    }
    final raw = (data['role'] ?? data['Role'])?.toString().trim();
    if (raw != null && raw.isNotEmpty) {
      return raw;
    }
    return null;
  }

  /// Recherche un document utilisateur existant par son e-mail dans Firestore
  /// (donne priorité au document possédant le rôle ADMIN s'il existe des doublons).
  static Future<String?> findUidByEmail(String email) async {
    final docs = await _findAllUserDocsByEmail(email);
    if (docs.isEmpty) return null;

    for (final d in docs) {
      final role = _extractRoleStatic(d);
      if (AdminConfig.isAdminAccount(role: role)) {
        final id = d['_docId']?.toString();
        if (id != null && id.isNotEmpty) return id;
      }
    }
    return docs.first['_docId']?.toString();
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

      // Ne jamais rétrograder un compte déjà marqué ADMIN dans Firebase Console
      final existingRole = docSnap.exists ? (docSnap.data()?['role'] as String?) : null;
      final effectiveRole =
          (existingRole != null && existingRole.toUpperCase().contains('ADMIN'))
              ? existingRole
              : role;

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
        'role': effectiveRole,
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

  /// Récupère les données du document utilisateur depuis Firestore (SDK ou REST Linux)
  Future<Map<String, dynamic>?> getUserProfile(String uid) async {
    if (uid.isEmpty || uid == 'guest_user') return null;
    if (isAvailable) {
      try {
        final docSnap = await _db
            .collection('users')
            .doc(uid)
            .get()
            .timeout(const Duration(seconds: 4));
        if (docSnap.exists) {
          return docSnap.data();
        }
      } catch (e) {
        debugPrint('FIRESTORE_LOG: Erreur lors de la récupération du profil `users/$uid`: $e');
      }
      return null;
    }
    return FirestoreRestClient().getDocument('users', uid);
  }

  String? _extractRoleFromData(Map<String, dynamic>? data) =>
      _extractRoleStatic(data);

  /// Lit le rôle à jour directement depuis Firebase Firestore (par UID et par e-mail,
  /// sur SDK natif ET via REST sur Linux Desktop) afin qu'un changement de rôle
  /// effectué dans la console Firebase soit pris en compte immédiatement.
  Future<String?> fetchLiveUserRole({String? uid, String? email}) async {
    try {
      String? fallbackRole;
      String? targetUid = (uid != null && uid.isNotEmpty && uid != 'guest_user')
          ? uid
          : null;
      if (targetUid == null && isAvailable && _auth.currentUser != null) {
        targetUid = _auth.currentUser!.uid;
      }

      if (targetUid != null) {
        final data = await getUserProfile(targetUid)
            .timeout(const Duration(seconds: 4), onTimeout: () => null);
        final role = _extractRoleFromData(data);
        if (role != null) {
          if (AdminConfig.isAdminAccount(role: role)) {
            return 'ROLE_ADMIN';
          }
          fallbackRole = role;
        }
      }

      final cleanEmail = (email ??
              (isAvailable ? _auth.currentUser?.email : null) ??
              '')
          .trim()
          .toLowerCase();
      if (cleanEmail.isNotEmpty) {
        final matchingDocs = await _findAllUserDocsByEmail(cleanEmail)
            .timeout(const Duration(seconds: 4), onTimeout: () => const []);
        for (final docData in matchingDocs) {
          final role = _extractRoleFromData(docData);
          if (role != null) {
            if (AdminConfig.isAdminAccount(role: role)) {
              return 'ROLE_ADMIN';
            }
            fallbackRole ??= role;
          }
        }

        // Vérifier également un éventuel document indexé par hashEmail
        final hashed = hashEmail(cleanEmail);
        if (hashed != targetUid) {
          final data = await getUserProfile(hashed)
              .timeout(const Duration(seconds: 4), onTimeout: () => null);
          final role = _extractRoleFromData(data);
          if (role != null && AdminConfig.isAdminAccount(role: role)) {
            return 'ROLE_ADMIN';
          }
        }
      }
      return fallbackRole;
    } catch (e) {
      debugPrint('FIRESTORE_LOG: Lecture rôle temps réel ignorée: $e');
    }
    return null;
  }

  /// Charge le profil utilisateur depuis Firestore (SDK ou REST Linux),
  /// ou en crée un nouveau si inexistant.
  Future<UserProfile> loadOrCreateUserProfile({
    required String uid,
    required String email,
    String? fallbackName,
    String? fallbackPhotoUrl,
    String authProvider = 'firebase_auth',
  }) async {
    final cleanEmail = email.toLowerCase().trim();

    // 1. Chercher TOUS les documents existants pour cet e-mail (en priorisant ADMIN)
    final matchingDocs = await _findAllUserDocsByEmail(cleanEmail);
    Map<String, dynamic>? bestDoc;
    bool foundAdminDoc = false;

    for (final doc in matchingDocs) {
      final r = _extractRoleFromData(doc);
      if (AdminConfig.isAdminAccount(role: r)) {
        bestDoc = doc;
        foundAdminDoc = true;
        break;
      }
      bestDoc ??= doc;
    }

    // 2. Vérifier aussi l'UID Auth direct si différent
    Map<String, dynamic>? authUidData;
    if (uid.isNotEmpty && uid != 'guest_user') {
      final bestDocId = bestDoc?['_docId']?.toString();
      if (bestDocId != uid) {
        authUidData = await getUserProfile(uid);
        if (authUidData != null) {
          if (AdminConfig.isAdminAccount(role: _extractRoleFromData(authUidData))) {
            foundAdminDoc = true;
            bestDoc ??= authUidData;
          } else {
            bestDoc ??= authUidData;
          }
        }
      }
    }

    final effectiveUid = bestDoc?['_docId']?.toString() ??
        (uid != 'guest_user' && uid.isNotEmpty ? uid : hashEmail(cleanEmail));

    if (bestDoc != null && bestDoc.isNotEmpty) {
      final name = bestDoc['name'] as String? ??
          bestDoc['displayName'] as String? ??
          fallbackName ??
          cleanEmail.split('@').first;
      final age = (bestDoc['age'] is int)
          ? bestDoc['age'] as int
          : int.tryParse(bestDoc['age']?.toString() ?? '') ?? 30;
      final birthStr =
          bestDoc['birth_date'] as String? ?? bestDoc['birthDate'] as String?;
      final parsedBirthDate =
          birthStr != null ? DateTime.tryParse(birthStr) : null;
      final genderStr = bestDoc['gender'] as String?;
      final professionStr = bestDoc['profession'] as String?;
      final photoUrl = bestDoc['photo_url'] as String? ??
          bestDoc['photoUrl'] as String? ??
          fallbackPhotoUrl;
      final storedRole = _extractRoleFromData(bestDoc);
      final authStoredRole = _extractRoleFromData(authUidData);
      final isAdmin = foundAdminDoc ||
          AdminConfig.isAdminAccount(email: cleanEmail, role: storedRole) ||
          AdminConfig.isAdminAccount(role: authStoredRole);
      final resolvedRole = isAdmin
          ? 'ROLE_ADMIN'
          : (storedRole ?? authStoredRole ?? 'ROLE_PATIENT');

      debugPrint(
        'FIRESTORE_LOG: Profil extrait de `users/$effectiveUid` pour $cleanEmail ($name, role=$resolvedRole)',
      );

      return UserProfile(
        name: name,
        age: age,
        birthDate: parsedBirthDate,
        gender: Gender.values.firstWhere(
          (g) => g.name == genderStr,
          orElse: () => Gender.homme,
        ),
        profession: Profession.values.firstWhere(
          (p) => p.name == professionStr,
          orElse: () => Profession.taxi,
        ),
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
