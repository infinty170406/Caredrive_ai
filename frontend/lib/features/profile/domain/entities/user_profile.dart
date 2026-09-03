enum Gender { homme, femme }
enum Profession { taxi, chauffeurBus, camion, mototaxi }

class UserProfile {
  final String name;
  final int? _ageOverride;
  final DateTime? birthDate;
  final Gender gender;
  final Profession profession;
  final String? photoUrl;
  final String? phone;
  final String? email;

  const UserProfile({
    required this.name,
    int? age,
    this.birthDate,
    required this.gender,
    required this.profession,
    this.photoUrl,
    this.phone,
    this.email,
  }) : _ageOverride = age;

  int get age {
    if (birthDate != null) {
      final now = DateTime.now();
      int yrs = now.year - birthDate!.year;
      if (now.month < birthDate!.month ||
          (now.month == birthDate!.month && now.day < birthDate!.day)) {
        yrs--;
      }
      return yrs.clamp(16, 120);
    }
    return _ageOverride ?? 30;
  }

  String get initials {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'CD';
    final parts = trimmed.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts.isNotEmpty && parts[0].isNotEmpty ? parts[0][0].toUpperCase() : 'CD';
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'age': age,
        'birth_date': birthDate?.toIso8601String().split('T').first,
        'gender': gender.name,
        'profession': profession.name,
        'photo_url': photoUrl,
        'phone': phone,
        'email': email,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    DateTime? parsedDate;
    final birthStr = json['birth_date'] as String? ?? json['birthDate'] as String?;
    if (birthStr != null && birthStr.isNotEmpty) {
      parsedDate = DateTime.tryParse(birthStr);
    }

    return UserProfile(
      name: json['name'] as String? ?? '',
      age: json['age'] as int?,
      birthDate: parsedDate,
      gender: Gender.values.firstWhere(
        (g) => g.name == json['gender'],
        orElse: () => Gender.homme,
      ),
      profession: Profession.values.firstWhere(
        (p) => p.name == json['profession'],
        orElse: () => Profession.taxi,
      ),
      photoUrl: json['photo_url'] as String? ?? json['photoUrl'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
    );
  }
}
