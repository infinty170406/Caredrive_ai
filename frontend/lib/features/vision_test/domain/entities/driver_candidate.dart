/// Classe de permis visée — détermine les normes d'aptitude applicables.
///
/// Permis léger : A, B. Permis lourd : C, D, E.
enum LicenseClass {
  a('A'),
  b('B'),
  c('C'),
  d('D'),
  e('E');

  final String code;
  const LicenseClass(this.code);

  bool get isHeavy =>
      this == LicenseClass.c || this == LicenseClass.d || this == LicenseClass.e;

  String get label {
    switch (this) {
      case a:
        return 'A — Moto / cyclomoteur';
      case b:
        return 'B — Véhicule léger';
      case c:
        return 'C — Poids lourd / marchandises';
      case d:
        return 'D — Transport de personnes';
      case e:
        return 'E — Ensemble de véhicules';
    }
  }

  static LicenseClass fromCode(String code) {
    return LicenseClass.values.firstWhere(
      (c) => c.code == code.toUpperCase(),
      orElse: () => LicenseClass.b,
    );
  }
}

/// Candidat au dépistage — identité civile et routière (table `drivers`).
class DriverCandidate {
  final String id;
  final String nationalId;
  final String firstName;
  final String lastName;
  final DateTime birthDate;
  final String gender;
  final String phoneNumber;
  final String region;
  final String drivingLicenseNumber;
  final LicenseClass licenseClassTargeted;
  final bool hasSpectaclesCorrection;

  /// Œil unique (monophtalmie) — déclaré par l'agent (cas clinique). Le
  /// barème impose alors > 6/10 (léger) ou ≥ 8/10 (lourd) sur l'œil unique.
  final bool isMonophtalmie;

  const DriverCandidate({
    required this.id,
    required this.nationalId,
    required this.firstName,
    required this.lastName,
    required this.birthDate,
    required this.gender,
    required this.phoneNumber,
    required this.region,
    required this.drivingLicenseNumber,
    required this.licenseClassTargeted,
    this.hasSpectaclesCorrection = false,
    this.isMonophtalmie = false,
  });

  String get fullName => '$firstName $lastName'.trim();

  int get age {
    final today = DateTime.now();
    var years = today.year - birthDate.year;
    final birthdayPassed = (today.month > birthDate.month) ||
        (today.month == birthDate.month && today.day >= birthDate.day);
    if (!birthdayPassed) years--;
    return years;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'national_id': nationalId,
        'first_name': firstName,
        'last_name': lastName,
        'birth_date': birthDate.toIso8601String(),
        'gender': gender,
        'phone_number': phoneNumber,
        'region': region,
        'license_number': drivingLicenseNumber,
        'license_class_targeted': licenseClassTargeted.code,
        'has_spectacles_correction': hasSpectaclesCorrection,
        'is_monophtalmie': isMonophtalmie,
      };
}
