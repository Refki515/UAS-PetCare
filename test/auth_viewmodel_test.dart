import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/data/auth_repository.dart';
import 'package:petcare/model/user_account.dart';
import 'package:petcare/viewmodel/auth_viewmodel.dart';

void main() {
  test('Login akun demo Pemilik Hewan dan Admin membedakan role', () async {
    final vm = AuthViewModel(repository: MemoryAuthRepository(initialAccounts: const [
      UserAccount(id: 'owner', name: 'Pemilik', email: 'owner@example.test',
        password: 'test-only'),
      UserAccount(id: 'admin', name: 'Pengelola', email: 'admin@example.test',
        password: 'test-only', role: UserRole.admin),
    ]));
    addTearDown(vm.dispose);

    await vm.restoreSession();
    expect(vm.isAuthenticated, isFalse);

    final userOk = await vm.login('owner@example.test', 'test-only');
    expect(userOk, isTrue);
    expect(vm.isAuthenticated, isTrue);
    expect(vm.isAdmin, isFalse);
    expect(vm.currentUser!.role, UserRole.user);

    await vm.logout();
    expect(vm.isAuthenticated, isFalse);

    final adminOk = await vm.login('admin@example.test', 'test-only');
    expect(adminOk, isTrue);
    expect(vm.isAdmin, isTrue);
    expect(vm.currentUser!.role, UserRole.admin);
  });

  test(
    'Register akun baru, validasi input, update profil, dan duplikat email',
    () async {
      final repo = MemoryAuthRepository();
      final vm = AuthViewModel(repository: repo);
      addTearDown(vm.dispose);

      // Validasi password mismatch
      final mismatch = await vm.register(
        name: 'Refki',
        email: 'baru@petcare.id',
        password: 'password1',
        confirmPassword: 'password2',
        role: UserRole.user,
      );
      expect(mismatch, isFalse);
      expect(vm.errorMessage, isNotNull);

      // Register berhasil
      final ok = await vm.register(
        name: 'Refki Baru',
        email: 'baru@petcare.id',
        password: 'password123',
        confirmPassword: 'password123',
        role: UserRole.admin,
        favoritePet: 'Kelinci',
      );
      expect(ok, isTrue);
      expect(vm.isAuthenticated, isTrue);
      expect(vm.isAdmin, isTrue);
      expect(vm.currentUser!.favoritePet, 'Kelinci');

      // Update profil
      final updated = await vm.updateProfile(
        name: 'Refki Updated',
        favoritePet: 'Hamster',
        bio: 'Bio baru',
      );
      expect(updated, isTrue);
      expect(vm.currentUser!.name, 'Refki Updated');
      expect(vm.currentUser!.favoritePet, 'Hamster');
      expect(vm.currentUser!.bio, 'Bio baru');

      // Logout & coba daftar email yang sama harus ditolak
      await vm.logout();
      final dup = await vm.register(
        name: 'Duplikat',
        email: 'baru@petcare.id',
        password: 'password123',
        confirmPassword: 'password123',
        role: UserRole.user,
      );
      expect(dup, isFalse);
      expect(vm.errorMessage, contains('terdaftar'));
    },
  );
}
