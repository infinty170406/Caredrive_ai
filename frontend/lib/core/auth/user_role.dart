enum UserRole {
  admin('ADMIN', 'ROLE_ADMIN'),
  examiner('EXAMINER', 'ROLE_EXAMINER'),
  doctor('DOCTOR', 'ROLE_DOCTOR'),
  patient('PATIENT', 'ROLE_PATIENT');

  final String code;
  final String springRole;

  const UserRole(this.code, this.springRole);

  static UserRole fromString(String role) {
    final cleanRole = role.toUpperCase().replaceAll('ROLE_', '');
    switch (cleanRole) {
      case 'ADMIN':
        return UserRole.admin;
      case 'EXAMINER':
        return UserRole.examiner;
      case 'DOCTOR':
        return UserRole.doctor;
      case 'PATIENT':
      case 'CANDIDATE':
        return UserRole.patient;
      default:
        return UserRole.examiner;
    }
  }
}
