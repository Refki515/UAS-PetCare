import '../model/user_account.dart';

abstract class AuthRepository {
  Future<UserAccount?> getCurrentUser();
  Future<UserAccount> login(String email, String password);
  Future<void> sendPasswordResetEmail(String email);
  Future<UserAccount> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    String favoritePet = '',
  });
  Future<UserAccount> updateProfile({
    required String name,
    required String favoritePet,
    required String bio,
  });
  Future<void> logout();
}

class MemoryAuthRepository implements AuthRepository {
  MemoryAuthRepository({List<UserAccount>? initialAccounts, String? sessionId})
    : _accounts = List<UserAccount>.from(initialAccounts ?? const []),
      _sessionId = sessionId;

  final List<UserAccount> _accounts;
  String? _sessionId;

  @override
  Future<UserAccount?> getCurrentUser() async {
    if (_sessionId == null) return null;
    for (final account in _accounts) {
      if (account.id == _sessionId) return account;
    }
    return null;
  }

  @override
  Future<UserAccount> login(String email, String password) async {
    final normalizedEmail = email.trim().toLowerCase();
    for (final account in _accounts) {
      if (account.email.toLowerCase() == normalizedEmail &&
          account.password == password) {
        _sessionId = account.id;
        return account;
      }
    }
    throw const FormatException('Email atau kata sandi salah.');
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    throw const FormatException('Pengiriman email memerlukan Firebase.');
  }

  @override
  Future<UserAccount> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    String favoritePet = '',
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (_accounts.any((a) => a.email.toLowerCase() == normalizedEmail)) {
      throw const FormatException('Email sudah terdaftar. Silakan masuk.');
    }
    final created = UserAccount(
      id: 'user-${_accounts.length + 1}',
      name: name.trim(),
      email: normalizedEmail,
      password: password,
      role: role,
      favoritePet: favoritePet.trim(),
      bio: role == UserRole.admin
          ? 'Pengelola konten & dokter hewan PetCare.'
          : 'Pemilik hewan peliharaan di PetCare.',
    );
    _accounts.add(created);
    _sessionId = created.id;
    return created;
  }

  @override
  Future<UserAccount> updateProfile({
    required String name,
    required String favoritePet,
    required String bio,
  }) async {
    final index = _accounts.indexWhere((a) => a.id == _sessionId);
    if (index == -1) {
      throw const FormatException('Akun tidak ditemukan.');
    }
    final updated = _accounts[index].copyWith(
      name: name.trim(),
      favoritePet: favoritePet.trim(),
      bio: bio.trim(),
    );
    _accounts[index] = updated;
    return updated;
  }

  @override
  Future<void> logout() async {
    _sessionId = null;
  }
}
