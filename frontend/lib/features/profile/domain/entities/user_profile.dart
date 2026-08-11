enum Gender { homme, femme }
enum Profession { taxi, chauffeurBus, camion, mototaxi }

class UserProfile {
  final String name;
  final int age;
  final Gender gender;
  final Profession profession;
  final String? photoUrl;
  final String? phone;

  const UserProfile({
    required this.name,
    required this.age,
    required this.gender,
    required this.profession,
    this.photoUrl,
    this.phone,
  });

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
        'gender': gender.name,
        'profession': profession.name,
        'photo_url': photoUrl,
        'phone': phone,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        name: json['name'] as String? ?? '',
        age: json['age'] as int? ?? 0,
        gender: Gender.values.firstWhere(
          (g) => g.name == json['gender'],
          orElse: () => Gender.homme,
        ),
        profession: Profession.values.firstWhere(
          (p) => p.name == json['profession'],
          orElse: () => Profession.taxi,
        ),
        photoUrl: json['photo_url'] as String?,
        phone: json['phone'] as String?,
      );
}
