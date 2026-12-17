import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/firebase_auth_repository.dart';
import 'data/notification_service.dart';
import 'view/auth_pages.dart';
import 'view/home_page.dart';
import 'viewmodel/auth_viewmodel.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    const debugToken = String.fromEnvironment('PETCARE_APP_CHECK_DEBUG_TOKEN');
    try {
      await FirebaseAppCheck.instance.activate(
        providerAndroid: kDebugMode
            ? AndroidDebugProvider(
                debugToken: debugToken.isEmpty ? null : debugToken,
              )
            : const AndroidPlayIntegrityProvider(),
      );
    } on FirebaseException catch (error) {
      debugPrint('Firebase App Check: ${error.code}');
    }
  }
  await NotificationService.instance.init();
  runApp(const PetCareApp());
}

class PetCareApp extends StatelessWidget {
  const PetCareApp({super.key, this.home = const _AuthGate()});

  final Widget home;

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFFAE45);
    final colors =
        ColorScheme.fromSeed(
          seedColor: accent,
          brightness: Brightness.light,
        ).copyWith(
          primary: accent,
          onPrimary: const Color(0xFF342513),
          surface: const Color(0xFFF6F6F5),
          onSurface: const Color(0xFF202020),
          onSurfaceVariant: const Color(0xFF73716D),
          outlineVariant: const Color(0xFFEAE8E4),
          primaryContainer: const Color(0xFFFFEED5),
          onPrimaryContainer: const Color(0xFF80501C),
        );
    OutlineInputBorder inputBorder(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color),
    );
    return MaterialApp(
      title: 'PetCare',
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Roboto',
        useMaterial3: true,
        colorScheme: colors,
        scaffoldBackgroundColor: colors.surface,
        textTheme: const TextTheme(
          headlineMedium: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.8,
            height: 1.22,
          ),
          headlineSmall: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.6,
            height: 1.25,
          ),
          titleLarge: TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
          titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          titleSmall: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          bodyLarge: TextStyle(fontSize: 16, height: 1.6),
          bodyMedium: TextStyle(fontSize: 14, height: 1.55),
          bodySmall: TextStyle(fontSize: 12, height: 1.5),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: colors.surface,
          foregroundColor: colors.onSurface,
          surfaceTintColor: Colors.transparent,
          centerTitle: true,
          elevation: 0,
          titleTextStyle: TextStyle(
            fontFamily: 'Roboto',
            color: colors.onSurface,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          hintStyle: TextStyle(color: colors.onSurfaceVariant, fontSize: 14),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          border: inputBorder(colors.outlineVariant),
          enabledBorder: inputBorder(colors.outlineVariant),
          focusedBorder: inputBorder(accent),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: Colors.white,
          selectedColor: colors.primary,
          side: BorderSide(color: colors.outlineVariant),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          labelStyle: TextStyle(
            fontFamily: 'Roboto',
            color: colors.onSurface,
            fontSize: 13,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          showCheckmark: false,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: const Color(0xFF8B5700)),
        ),
        dividerTheme: DividerThemeData(
          color: colors.outlineVariant,
          thickness: 1,
          space: 1,
        ),
      ),
      home: home,
    );
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  final _authViewModel = AuthViewModel(repository: FirebaseAuthRepository());

  @override
  void initState() {
    super.initState();
    _authViewModel.restoreSession();
  }

  @override
  void dispose() {
    _authViewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _authViewModel,
      builder: (context, _) {
        if (_authViewModel.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (!_authViewModel.isAuthenticated) {
          return LoginPage(viewModel: _authViewModel);
        }
        return PetCareShell(
          key: ValueKey(_authViewModel.currentUser!.id),
          authViewModel: _authViewModel,
        );
      },
    );
  }
}
