enum UserRole {
  user('Pemilik Hewan', 'user'),
  admin('Admin / Dokter Hewan', 'admin');

  const UserRole(this.label, this.key);
  final String label;
  final String key;

  static UserRole fromKey(String? key) =>
      key == 'admin' ? UserRole.admin : UserRole.user;
}

class UserAccount {
  const UserAccount({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    this.role = UserRole.user,
    this.favoritePet = '',
    this.bio = '',
  });

  final String id;
  final String name;
  final String email;
  final String password;
  final UserRole role;
  final String favoritePet;
  final String bio;

  bool get isAdmin => role == UserRole.admin;

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'P';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  UserAccount copyWith({
    String? id,
    String? name,
    String? email,
    String? password,
    UserRole? role,
    String? favoritePet,
    String? bio,
  }) => UserAccount(
    id: id ?? this.id,
    name: name ?? this.name,
    email: email ?? this.email,
    password: password ?? this.password,
    role: role ?? this.role,
    favoritePet: favoritePet ?? this.favoritePet,
    bio: bio ?? this.bio,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'password': password,
    'role': role.key,
    'favoritePet': favoritePet,
    'bio': bio,
  };

  factory UserAccount.fromJson(Map<String, dynamic> json) => UserAccount(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    email: json['email'] as String? ?? '',
    password: json['password'] as String? ?? '',
    role: UserRole.fromKey(json['role'] as String?),
    favoritePet: json['favoritePet'] as String? ?? '',
    bio: json['bio'] as String? ?? '',
  );
}
