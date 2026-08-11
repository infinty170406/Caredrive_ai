import 'sync_model.dart';

/// Représente un échantillon de temps UTC pour les horodatages client.
DateTime _now() => DateTime.now().toUtc();

/// Entité miroir de la table `drivers`.
class DriverProfile extends SyncModel {
  final String nationalId;
  final String firstName;
  final String lastName;
  final DateTime birthDate;
  final String gender;
  final String? phoneNumber;
  final String licenseClassTargeted; // A | B | C | D | E
  final bool hasSpectaclesCorrection;

  const DriverProfile({
    required super.id,
    required super.createdAt,
    required super.updatedAt,
    required this.nationalId,
    required this.firstName,
    required this.lastName,
    required this.birthDate,
    required this.gender,
    this.phoneNumber,
    required this.licenseClassTargeted,
    this.hasSpectaclesCorrection = false,
    super.isSynced,
    super.syncAttempts,
    super.lastSyncError,
  });

  String get fullName => '$firstName $lastName';

  /// Licence lourde = C, D, E.
  bool get isHeavyLicense =>
      licenseClassTargeted == 'C' ||
      licenseClassTargeted == 'D' ||
      licenseClassTargeted == 'E';

  factory DriverProfile.fromSyncJson(Map<String, dynamic> json) {
    return DriverProfile(
      id: json['id'],
      createdAt: DateTime.parse(json['client_created_at']),
      updatedAt: DateTime.parse(json['client_updated_at']),
      nationalId: json['national_id'],
      firstName: json['first_name'],
      lastName: json['last_name'],
      birthDate: DateTime.parse(json['birth_date']),
      gender: json['gender'],
      phoneNumber: json['phone_number'],
      licenseClassTargeted: json['license_class_targeted'],
      hasSpectaclesCorrection: json['has_spectacles_correction'] ?? false,
      isSynced: json['is_synced'] ?? false,
      syncAttempts: json['sync_attempts'] ?? 0,
      lastSyncError: json['last_sync_error'],
    );
  }

  @override
  DriverProfile copyWith({
    DateTime? updatedAt,
    bool? isSynced,
    int? syncAttempts,
    String? lastSyncError,
  }) {
    return DriverProfile(
      id: id,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      nationalId: nationalId,
      firstName: firstName,
      lastName: lastName,
      birthDate: birthDate,
      gender: gender,
      phoneNumber: phoneNumber,
      licenseClassTargeted: licenseClassTargeted,
      hasSpectaclesCorrection: hasSpectaclesCorrection,
      isSynced: isSynced ?? this.isSynced,
      syncAttempts: syncAttempts ?? this.syncAttempts,
      lastSyncError: lastSyncError ?? this.lastSyncError,
    );
  }

  @override
  Map<String, dynamic> toSyncJson() => {
        'id': id,
        'national_id': nationalId,
        'first_name': firstName,
        'last_name': lastName,
        'birth_date': birthDate.toIso8601String(),
        'gender': gender,
        'phone_number': phoneNumber,
        'license_class_targeted': licenseClassTargeted,
        'has_spectacles_correction': hasSpectaclesCorrection,
        'client_created_at': createdAt.toIso8601String(),
        'client_updated_at': updatedAt.toIso8601String(),
        'is_synced': isSynced,
        'sync_attempts': syncAttempts,
        'last_sync_error': lastSyncError,
      };

  factory DriverProfile.newLocal({
    required String id,
    required String nationalId,
    required String firstName,
    required String lastName,
    required DateTime birthDate,
    required String gender,
    String? phoneNumber,
    required String licenseClassTargeted,
    bool hasSpectaclesCorrection = false,
  }) {
    final now = _now();
    return DriverProfile(
      id: id,
      createdAt: now,
      updatedAt: now,
      nationalId: nationalId,
      firstName: firstName,
      lastName: lastName,
      birthDate: birthDate,
      gender: gender,
      phoneNumber: phoneNumber,
      licenseClassTargeted: licenseClassTargeted,
      hasSpectaclesCorrection: hasSpectaclesCorrection,
    );
  }
}

/// Entité miroir de la table `screening_sessions`.
class ScreeningSession extends SyncModel {
  final String driverId;
  final String? examinerId;
  final DateTime sessionDate;
  final String deviceModel;
  final double ppiUsed;
  final bool globalEligibilityResult;

  const ScreeningSession({
    required super.id,
    required super.createdAt,
    required super.updatedAt,
    required this.driverId,
    this.examinerId,
    required this.sessionDate,
    required this.deviceModel,
    required this.ppiUsed,
    this.globalEligibilityResult = false,
    super.isSynced,
    super.syncAttempts,
    super.lastSyncError,
  });

  factory ScreeningSession.newLocal({
    required String id,
    required String driverId,
    String? examinerId,
    required String deviceModel,
    required double ppiUsed,
  }) {
    final now = _now();
    return ScreeningSession(
      id: id,
      createdAt: now,
      updatedAt: now,
      driverId: driverId,
      examinerId: examinerId,
      sessionDate: now,
      deviceModel: deviceModel,
      ppiUsed: ppiUsed,
    );
  }

  @override
  ScreeningSession copyWith({
    DateTime? updatedAt,
    bool? isSynced,
    int? syncAttempts,
    String? lastSyncError,
  }) {
    return ScreeningSession(
      id: id,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      driverId: driverId,
      examinerId: examinerId,
      sessionDate: sessionDate,
      deviceModel: deviceModel,
      ppiUsed: ppiUsed,
      globalEligibilityResult: globalEligibilityResult,
      isSynced: isSynced ?? this.isSynced,
      syncAttempts: syncAttempts ?? this.syncAttempts,
      lastSyncError: lastSyncError ?? this.lastSyncError,
    );
  }

  @override
  Map<String, dynamic> toSyncJson() => {
        'id': id,
        'driver_id': driverId,
        'examiner_id': examinerId,
        'session_date': sessionDate.toIso8601String(),
        'device_model': deviceModel,
        'ppi_used': ppiUsed,
        'global_eligibility_result': globalEligibilityResult,
        'client_created_at': createdAt.toIso8601String(),
        'client_updated_at': updatedAt.toIso8601String(),
        'is_synced': isSynced,
        'sync_attempts': syncAttempts,
        'last_sync_error': lastSyncError,
      };

  factory ScreeningSession.fromSyncJson(Map<String, dynamic> json) {
    return ScreeningSession(
      id: json['id'],
      createdAt: DateTime.parse(json['client_created_at']),
      updatedAt: DateTime.parse(json['client_updated_at']),
      driverId: json['driver_id'],
      examinerId: json['examiner_id'],
      sessionDate: DateTime.parse(json['session_date']),
      deviceModel: json['device_model'],
      ppiUsed: (json['ppi_used'] as num).toDouble(),
      globalEligibilityResult: json['global_eligibility_result'] ?? false,
      isSynced: json['is_synced'] ?? false,
      syncAttempts: json['sync_attempts'] ?? 0,
      lastSyncError: json['last_sync_error'],
    );
  }
}

/// Entité miroir de la table `visual_acuity_tests`.
class VisualAcuityTest extends SyncModel {
  final String sessionId;
  final String eyeTested; // LEFT | RIGHT | BINOCULAR
  final double physicalDistanceCm;
  final double measuredAcuity;
  final bool isCompliant;
  final int totalOptotypesPresented;
  final int correctAnswers;

  const VisualAcuityTest({
    required super.id,
    required super.createdAt,
    required super.updatedAt,
    required this.sessionId,
    required this.eyeTested,
    required this.physicalDistanceCm,
    required this.measuredAcuity,
    required this.isCompliant,
    required this.totalOptotypesPresented,
    required this.correctAnswers,
    super.isSynced,
    super.syncAttempts,
    super.lastSyncError,
  });

  factory VisualAcuityTest.newLocal({
    required String id,
    required String sessionId,
    required String eyeTested,
    required double physicalDistanceCm,
    required double measuredAcuity,
    required bool isCompliant,
    required int totalOptotypesPresented,
    required int correctAnswers,
  }) {
    final now = _now();
    return VisualAcuityTest(
      id: id,
      createdAt: now,
      updatedAt: now,
      sessionId: sessionId,
      eyeTested: eyeTested,
      physicalDistanceCm: physicalDistanceCm,
      measuredAcuity: measuredAcuity,
      isCompliant: isCompliant,
      totalOptotypesPresented: totalOptotypesPresented,
      correctAnswers: correctAnswers,
    );
  }

  @override
  VisualAcuityTest copyWith({
    DateTime? updatedAt,
    bool? isSynced,
    int? syncAttempts,
    String? lastSyncError,
  }) {
    return VisualAcuityTest(
      id: id,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      sessionId: sessionId,
      eyeTested: eyeTested,
      physicalDistanceCm: physicalDistanceCm,
      measuredAcuity: measuredAcuity,
      isCompliant: isCompliant,
      totalOptotypesPresented: totalOptotypesPresented,
      correctAnswers: correctAnswers,
      isSynced: isSynced ?? this.isSynced,
      syncAttempts: syncAttempts ?? this.syncAttempts,
      lastSyncError: lastSyncError ?? this.lastSyncError,
    );
  }

  @override
  Map<String, dynamic> toSyncJson() => {
        'id': id,
        'session_id': sessionId,
        'eye_tested': eyeTested,
        'physical_distance_cm': physicalDistanceCm,
        'measured_acuity': measuredAcuity,
        'is_compliant': isCompliant,
        'total_optotypes_presented': totalOptotypesPresented,
        'correct_answers': correctAnswers,
        'client_created_at': createdAt.toIso8601String(),
        'client_updated_at': updatedAt.toIso8601String(),
        'is_synced': isSynced,
        'sync_attempts': syncAttempts,
        'last_sync_error': lastSyncError,
      };

  factory VisualAcuityTest.fromSyncJson(Map<String, dynamic> json) {
    return VisualAcuityTest(
      id: json['id'],
      createdAt: DateTime.parse(json['client_created_at']),
      updatedAt: DateTime.parse(json['client_updated_at']),
      sessionId: json['session_id'],
      eyeTested: json['eye_tested'],
      physicalDistanceCm: (json['physical_distance_cm'] as num).toDouble(),
      measuredAcuity: (json['measured_acuity'] as num).toDouble(),
      isCompliant: json['is_compliant'],
      totalOptotypesPresented: json['total_optotypes_presented'],
      correctAnswers: json['correct_answers'],
      isSynced: json['is_synced'] ?? false,
      syncAttempts: json['sync_attempts'] ?? 0,
      lastSyncError: json['last_sync_error'],
    );
  }
}
