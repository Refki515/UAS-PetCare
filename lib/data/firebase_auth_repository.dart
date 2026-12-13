import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../model/user_account.dart';
import 'auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  Map<String, dynamic> _toFirestore(UserAccount user) => {
    'id': user.id,
    'name': user.name,
    'email': user.email,
    'favoritePet': user.favoritePet,
    'bio': user.bio,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  Future<UserAccount> _fromDoc(
    String uid,
    String fallbackEmail,
    Map<String, dynamic>? data,
  ) async {
    final admin = await _firestore.collection('admins').doc(uid).get();
    return UserAccount(
      id: uid,
      name: (data?['name'] as String?) ?? fallbackEmail.split('@').first,
      email: fallbackEmail,
      password: '',
      role: admin.exists ? UserRole.admin : UserRole.user,
      favoritePet: data?['favoritePet'] as String? ?? '',
      bio: data?['bio'] as String? ?? '',
    );
  }

  @override
  Future<UserAccount?> getCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final snap = await _users.doc(user.uid).get();
    final account = await _fromDoc(user.uid, user.email ?? '', snap.data());
    if (!snap.exists) await _users.doc(user.uid).set(_toFirestore(account));
    return account;
  }

  @override
  Future<UserAccount> login(String email, String password) async {
    final cleanEmail = email.trim().toLowerCase();
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final user = cred.user!;
      final snap = await _users.doc(user.uid).get();
      final account = await _fromDoc(
        user.uid,
        user.email ?? cleanEmail,
        snap.data(),
      );
      if (!snap.exists) {
        await _users.doc(user.uid).set(_toFirestore(account));
      }
      return account;
    } on FirebaseAuthException catch (e) {
      throw FormatException(_mapAuthError(e));
    } catch (_) {
      await _auth.signOut();
      rethrow;
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (error) {
      switch (error.code) {
        // Keep the same confirmation for registered and unknown addresses.
        case 'user-not-found':
          return;
        case 'invalid-email':
        case 'network-request-failed':
        case 'too-many-requests':
          throw FormatException(_mapAuthError(error));
        default:
          throw const FormatException(
            'Tautan reset belum bisa dikirim. Coba lagi nanti.',
          );
      }
    }
  }

  @override
  Future<UserAccount> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    String favoritePet = '',
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final uid = cred.user!.uid;
      final account = UserAccount(
        id: uid,
        name: name.trim(),
        email: cleanEmail,
        password: '',
        role: UserRole.user,
        favoritePet: favoritePet.trim(),
        bio: 'Pemilik hewan peliharaan di PetCare.',
      );
      await _users.doc(uid).set(_toFirestore(account));
      return account;
    } on FirebaseAuthException catch (e) {
      throw FormatException(_mapAuthError(e));
    } catch (_) {
      await _auth.signOut();
      rethrow;
    }
  }

  @override
  Future<UserAccount> updateProfile({
    required String name,
    required String favoritePet,
    required String bio,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const FormatException('Sesi login tidak ditemukan.');
    }
    final current = await getCurrentUser();
    final updated =
        (current ??
                UserAccount(
                  id: user.uid,
                  name: name,
                  email: user.email ?? '',
                  password: '',
                ))
            .copyWith(
              name: name.trim(),
              favoritePet: favoritePet.trim(),
              bio: bio.trim(),
            );
    await _users.doc(user.uid).update({
      'name': updated.name,
      'favoritePet': updated.favoritePet,
      'bio': updated.bio,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return updated;
  }

  @override
  Future<void> logout() async {
    await _auth.signOut();
  }

  String _mapAuthError(FirebaseAuthException e) {
    return switch (e.code) {
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => 'Email atau kata sandi salah.',
      'email-already-in-use' => 'Email sudah terdaftar. Silakan masuk.',
      'weak-password' => 'Kata sandi terlalu lemah (minimal 6 karakter).',
      'invalid-email' => 'Format email tidak valid.',
      'network-request-failed' =>
        'Koneksi internet bermasalah. Periksa jaringan Anda.',
      'too-many-requests' =>
        'Terlalu banyak percobaan. Coba lagi beberapa saat.',
      _ => 'Autentikasi gagal (${e.code}).',
    };
  }
}
