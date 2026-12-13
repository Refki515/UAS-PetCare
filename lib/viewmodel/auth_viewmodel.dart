import 'package:flutter/foundation.dart';

import '../data/auth_repository.dart';
import '../model/user_account.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel({AuthRepository? repository})
    : _repository = repository ?? MemoryAuthRepository();

  final AuthRepository _repository;

  UserAccount? _currentUser;
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _disposed = false;
  String? _errorMessage;

  UserAccount? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  Future<void> restoreSession() async {
    if (_disposed) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _currentUser = await _repository.getCurrentUser();
    } catch (_) {
      _currentUser = null;
    } finally {
      if (!_disposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> login(String email, String password) async {
    if (_disposed || _isSubmitting) return false;
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      _errorMessage = 'Masukkan alamat email yang valid.';
      notifyListeners();
      return false;
    }
    if (password.length < 6) {
      _errorMessage = 'Kata sandi minimal 6 karakter.';
      notifyListeners();
      return false;
    }
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _currentUser = await _repository.login(cleanEmail, password);
      return true;
    } on FormatException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal masuk. Silakan coba lagi.';
      return false;
    } finally {
      if (!_disposed) {
        _isSubmitting = false;
        notifyListeners();
      }
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String confirmPassword,
    required UserRole role,
    String favoritePet = '',
  }) async {
    if (_disposed || _isSubmitting) return false;
    if (name.trim().isEmpty) {
      _errorMessage = 'Nama lengkap wajib diisi.';
      notifyListeners();
      return false;
    }
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      _errorMessage = 'Masukkan alamat email yang valid.';
      notifyListeners();
      return false;
    }
    if (password.length < 6) {
      _errorMessage = 'Kata sandi minimal 6 karakter.';
      notifyListeners();
      return false;
    }
    if (password != confirmPassword) {
      _errorMessage = 'Konfirmasi kata sandi tidak cocok.';
      notifyListeners();
      return false;
    }
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _currentUser = await _repository.register(
        name: name,
        email: cleanEmail,
        password: password,
        role: role,
        favoritePet: favoritePet,
      );
      return true;
    } on FormatException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Pendaftaran belum berhasil. Silakan coba lagi.';
      return false;
    } finally {
      if (!_disposed) {
        _isSubmitting = false;
        notifyListeners();
      }
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(cleanEmail)) {
      throw const FormatException('Masukkan alamat email yang valid.');
    }
    await _repository.sendPasswordResetEmail(cleanEmail);
  }

  Future<bool> updateProfile({
    required String name,
    required String favoritePet,
    required String bio,
  }) async {
    if (_disposed || _isSubmitting) return false;
    if (name.trim().isEmpty) {
      _errorMessage = 'Nama tampilan tidak boleh kosong.';
      notifyListeners();
      return false;
    }
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _currentUser = await _repository.updateProfile(
        name: name,
        favoritePet: favoritePet,
        bio: bio,
      );
      return true;
    } on FormatException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Profil belum bisa diperbarui.';
      return false;
    } finally {
      if (!_disposed) {
        _isSubmitting = false;
        notifyListeners();
      }
    }
  }

  Future<void> logout() async {
    if (_disposed) return;
    await _repository.logout();
    _currentUser = null;
    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
