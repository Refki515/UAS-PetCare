import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/data/auth_repository.dart';
import 'package:petcare/data/firebase_auth_repository.dart';
import 'package:petcare/main.dart';
import 'package:petcare/model/user_account.dart';
import 'package:petcare/view/auth_pages.dart';
import 'package:petcare/viewmodel/auth_viewmodel.dart';

import 'catalog_fixture.dart';

void main() {
  test('Reset forwards email to Firebase and masks unknown accounts', () async {
    final auth = _FakeFirebaseAuth();
    final repository = FirebaseAuthRepository(
      auth: auth,
      firestore: _UnusedFirestore(),
    );

    await repository.sendPasswordResetEmail('owner@example.test');
    expect(auth.email, 'owner@example.test');

    auth.errorCode = 'user-not-found';
    await repository.sendPasswordResetEmail('missing@example.test');
    expect(auth.email, 'missing@example.test');

    auth.errorCode = 'too-many-requests';
    await expectLater(
      repository.sendPasswordResetEmail('owner@example.test'),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('Terlalu banyak percobaan'),
        ),
      ),
    );
  });

  testWidgets(
    'Reset validates, retries, and keeps the login session signed out',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 600);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final repository = _ResetRepository();
      final viewModel = AuthViewModel(repository: repository);
      addTearDown(viewModel.dispose);
      await tester.pumpWidget(
        PetCareApp(home: LoginPage(viewModel: viewModel)),
      );

      await _enter(tester, 'login-email', '  OWNER@EXAMPLE.TEST  ');
      await _press(tester, 'open-password-reset');
      final email = find.byKey(const Key('reset-password-email'));
      expect(
        tester.widget<TextField>(email).controller!.text,
        'OWNER@EXAMPLE.TEST',
      );
      await _enter(tester, 'reset-password-email', 'invalid-email');
      await _press(tester, 'send-password-reset');
      expect(find.text('Masukkan alamat email yang valid.'), findsOneWidget);
      expect(repository.emails, isEmpty);

      await _enter(tester, 'reset-password-email', '  OWNER@EXAMPLE.TEST  ');
      await _press(tester, 'send-password-reset');
      final submit = find.byKey(const Key('send-password-reset'));
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      expect(repository.emails, ['owner@example.test']);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(email, findsOneWidget);
      repository.requests.single.completeError(
        const FormatException(
          'Koneksi internet bermasalah. Periksa jaringan Anda.',
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Koneksi internet bermasalah. Periksa jaringan Anda.'),
        findsOneWidget,
      );

      await _press(tester, 'send-password-reset');
      expect(repository.emails, ['owner@example.test', 'owner@example.test']);
      repository.requests.last.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.textContaining('Jika email terdaftar'), findsOneWidget);
      expect(viewModel.isAuthenticated, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Login validates email, toggles password, and signs in', (
    tester,
  ) async {
    final viewModel = AuthViewModel(
      repository: MemoryAuthRepository(
        initialAccounts: const [
          UserAccount(
            id: 'owner',
            name: 'Pemilik',
            email: 'owner@example.test',
            password: 'test-only',
          ),
        ],
      ),
    );
    addTearDown(viewModel.dispose);
    await tester.pumpWidget(PetCareApp(home: LoginPage(viewModel: viewModel)));

    await _press(tester, 'login-submit');
    expect(find.text('Masukkan alamat email yang valid.'), findsOneWidget);
    await _enter(tester, 'login-email', 'owner@example.test');
    await _enter(tester, 'login-password', 'test-only');
    final password = find.byKey(const Key('login-password'));
    expect(tester.widget<TextField>(password).obscureText, isTrue);
    await tester.tap(find.byTooltip('Tampilkan Kata sandi'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(password).obscureText, isFalse);

    await _press(tester, 'login-submit');
    expect(viewModel.currentUser?.id, 'owner');
  });

  testWidgets('Registration scrolls on small screens and keeps pet choice', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 610);
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final viewModel = AuthViewModel(repository: MemoryAuthRepository());
    addTearDown(viewModel.dispose);
    await tester.pumpWidget(
      PetCareApp(
        home: LoginPage(
          viewModel: viewModel,
          guideRepository: const FileGuideRepository(),
        ),
      ),
    );

    await _press(tester, 'open-register');
    await _press(tester, 'back-to-login');
    expect(find.byType(RegisterPage), findsNothing);
    await _press(tester, 'open-register');
    await _enter(tester, 'register-name', 'Pemilik Baru');
    await _enter(tester, 'register-email', 'baru@example.test');
    await _press(tester, 'register-favorite-pet');
    await tester.tap(find.text('Kelinci').last);
    await tester.pumpAndSettle();
    await _enter(tester, 'register-password', 'test-only');
    await _enter(tester, 'register-confirm', 'mismatch');
    await _press(tester, 'register-submit');
    expect(find.text('Konfirmasi kata sandi tidak cocok.'), findsOneWidget);

    await _enter(tester, 'register-confirm', 'test-only');
    await _press(tester, 'register-submit');
    expect(find.byType(RegisterPage), findsNothing);
    expect(viewModel.currentUser?.role, UserRole.user);
    expect(viewModel.currentUser?.favoritePet, 'Kelinci');
    expect(tester.takeException(), isNull);
  });
}

class _ResetRepository extends MemoryAuthRepository {
  final emails = <String>[];
  final requests = <Completer<void>>[];

  @override
  Future<void> sendPasswordResetEmail(String email) {
    emails.add(email);
    final request = Completer<void>();
    requests.add(request);
    return request.future;
  }
}

class _FakeFirebaseAuth extends Fake implements FirebaseAuth {
  String? email;
  String? errorCode;

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    ActionCodeSettings? actionCodeSettings,
  }) async {
    this.email = email;
    if (errorCode case final code?) throw FirebaseAuthException(code: code);
  }
}

class _UnusedFirestore extends Fake implements FirebaseFirestore {}

Future<void> _press(WidgetTester tester, String key) async {
  final target = find.byKey(Key(key));
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, String key, String value) async {
  final target = find.byKey(Key(key));
  await tester.ensureVisible(target);
  await tester.enterText(target, value);
  await tester.pumpAndSettle();
}
