import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/guide_repository.dart';
import '../model/user_account.dart';
import '../viewmodel/auth_viewmodel.dart';

const _cream = Color(0xFFFFEED5);
const _surface = Color(0xFFF6F6F5);
const _text = Color(0xFF202020);
const _white = Colors.white;
const _muted = Color(0xFF73716D);

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.viewModel,
    this.guideRepository = const GuideRepository(),
  });
  final GuideRepository guideRepository;
  final AuthViewModel viewModel;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _error = GlobalKey();
  bool _hidePassword = true;

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final ok = await widget.viewModel.login(_email.text, _password.text);
    if (ok) {
      TextInput.finishAutofillContext();
    } else if (mounted) {
      _showError(_error);
    }
  }

  Future<void> _openRegister() async {
    FocusScope.of(context).unfocus();
    widget.viewModel.clearError();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => RegisterPage(
          viewModel: widget.viewModel,
          guideRepository: widget.guideRepository,
        ),
      ),
    );
    if (mounted) widget.viewModel.clearError();
  }

  Future<void> _openPasswordReset() async {
    FocusScope.of(context).unfocus();
    final sent = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PasswordResetDialog(
        initialEmail: _email.text.trim(),
        send: widget.viewModel.sendPasswordResetEmail,
      ),
    );
    if (!mounted || sent != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Jika email terdaftar, tautan reset akan dikirim. '
          'Periksa kotak masuk dan folder spam.',
        ),
      ),
    );
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.viewModel,
    builder: (context, _) {
      final busy = widget.viewModel.isSubmitting;
      return _AuthPage(
        title: 'Selamat datang',
        description: 'Masuk untuk melihat jadwal dan panduan favoritmu.',
        children: [
          _AuthField(
            fieldKey: const Key('login-email'),
            label: 'Email',
            controller: _email,
            hint: 'nama@email.com',
            icon: Icons.mail_outline_rounded,
            enabled: !busy,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.username],
            onChanged: (_) => widget.viewModel.clearError(),
          ),
          _AuthField(
            fieldKey: const Key('login-password'),
            label: 'Kata sandi',
            controller: _password,
            hint: 'Masukkan kata sandi',
            icon: Icons.lock_outline_rounded,
            enabled: !busy,
            obscure: _hidePassword,
            toggleVisibility: () =>
                setState(() => _hidePassword = !_hidePassword),
            autofillHints: const [AutofillHints.password],
            onChanged: (_) => widget.viewModel.clearError(),
            onSubmitted: _submit,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: const Key('open-password-reset'),
              onPressed: busy ? null : _openPasswordReset,
              child: const Text('Lupa kata sandi?'),
            ),
          ),
          if (widget.viewModel.errorMessage case final message?)
            _AuthError(key: _error, message: message),
          _AuthSubmit(
            key: const Key('login-submit'),
            title: 'Masuk',
            busy: busy,
            onPressed: _submit,
          ),
          _AuthSwitch(
            label: 'Belum punya akun?',
            action: 'Daftar di sini',
            buttonKey: const Key('open-register'),
            onPressed: busy ? null : _openRegister,
          ),
        ],
      );
    },
  );
}

class _PasswordResetDialog extends StatefulWidget {
  const _PasswordResetDialog({required this.initialEmail, required this.send});

  final String initialEmail;
  final Future<void> Function(String email) send;

  @override
  State<_PasswordResetDialog> createState() => _PasswordResetDialogState();
}

class _PasswordResetDialogState extends State<_PasswordResetDialog> {
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _sending = false;
  String? _error;

  Future<void> _send() async {
    if (_sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.send(_email.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = error is FormatException
            ? error.message
            : 'Tautan reset belum bisa dikirim. Coba lagi nanti.';
      });
    }
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_sending,
    child: AlertDialog(
      scrollable: true,
      title: const Text('Reset kata sandi'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Masukkan email akun PetCare untuk menerima tautan reset.',
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('reset-password-email'),
            controller: _email,
            enabled: !_sending,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _send(),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            decoration: const InputDecoration(labelText: 'Email akun'),
          ),
          if (_error case final message?) ...[
            const SizedBox(height: 8),
            _AuthError(message: message),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _sending ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('send-password-reset'),
          onPressed: _sending ? null : _send,
          child: Text(_sending ? 'Mengirim…' : 'Kirim tautan'),
        ),
      ],
    ),
  );
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({
    super.key,
    required this.viewModel,
    required this.guideRepository,
  });
  final GuideRepository guideRepository;
  final AuthViewModel viewModel;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _error = GlobalKey();
  String? _favoritePet;
  late Future<GuideCatalog> _catalogRequest = widget.guideRepository.load();
  bool _hidePassword = true;
  bool _hideConfirmation = true;

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final pet = _favoritePet;
    if (pet == null) return;
    final ok = await widget.viewModel.register(
      name: _name.text,
      email: _email.text,
      password: _password.text,
      confirmPassword: _confirm.text,
      role: UserRole.user,
      favoritePet: pet,
    );
    if (!mounted) return;
    if (ok) {
      TextInput.finishAutofillContext();
      Navigator.of(context).pop();
    } else {
      _showError(_error);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.viewModel,
    builder: (context, _) {
      final busy = widget.viewModel.isSubmitting;
      return PopScope(
        canPop: !busy,
        child: _AuthPage(
          title: 'Buat akun',
          description: 'Siapkan akun untuk mulai merawat hewanmu.',
          compact: true,
          showBack: true,
          onBack: busy ? null : () => Navigator.of(context).pop(),
          children: [
            _AuthField(
              fieldKey: const Key('register-name'),
              label: 'Nama lengkap',
              hint: 'Masukkan nama lengkap',
              controller: _name,
              icon: Icons.person_outline_rounded,
              enabled: !busy,
              capitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              onChanged: (_) => widget.viewModel.clearError(),
            ),
            _AuthField(
              fieldKey: const Key('register-email'),
              label: 'Email',
              hint: 'nama@email.com',
              controller: _email,
              icon: Icons.mail_outline_rounded,
              enabled: !busy,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              onChanged: (_) => widget.viewModel.clearError(),
            ),
            _FieldLabel(
              label: 'Hewan peliharaan utama',
              child: FutureBuilder<GuideCatalog>(
                future: _catalogRequest,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const LinearProgressIndicator(
                      semanticsLabel: 'Memuat daftar jenis hewan',
                    );
                  }
                  if (!snapshot.hasData) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Daftar jenis hewan belum bisa dimuat.'),
                        TextButton(
                          onPressed: () => setState(() {
                            _catalogRequest = widget.guideRepository.load();
                          }),
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    );
                  }
                  final types = snapshot.data!.petTypes;
                  return DropdownButtonFormField<String>(
                    key: const Key('register-favorite-pet'),
                    hint: const Text('Pilih jenis hewan'),
                    initialValue: _favoritePet,
                    dropdownColor: _white,
                    iconEnabledColor: _text,
                    style: _fieldTextStyle,
                    isExpanded: true,
                    decoration: _fieldDecoration(
                      Icons.pets_outlined,
                      label: 'Hewan peliharaan utama',
                    ),
                    items: [
                      for (final pet in types)
                        DropdownMenuItem(value: pet, child: Text(pet)),
                    ],
                    onChanged: busy
                        ? null
                        : (pet) {
                            if (pet != null) setState(() => _favoritePet = pet);
                          },
                  );
                },
              ),
            ),
            _AuthField(
              fieldKey: const Key('register-password'),
              label: 'Kata sandi',
              hint: 'Minimal 6 karakter',
              controller: _password,
              icon: Icons.lock_outline_rounded,
              enabled: !busy,
              obscure: _hidePassword,
              toggleVisibility: () =>
                  setState(() => _hidePassword = !_hidePassword),
              autofillHints: const [AutofillHints.newPassword],
              onChanged: (_) => widget.viewModel.clearError(),
            ),
            _AuthField(
              fieldKey: const Key('register-confirm'),
              label: 'Ulangi kata sandi',
              hint: 'Masukkan kata sandi yang sama',
              controller: _confirm,
              icon: Icons.lock_reset_rounded,
              enabled: !busy,
              obscure: _hideConfirmation,
              toggleVisibility: () =>
                  setState(() => _hideConfirmation = !_hideConfirmation),
              autofillHints: const [AutofillHints.newPassword],
              onChanged: (_) => widget.viewModel.clearError(),
              onSubmitted: _submit,
            ),
            if (widget.viewModel.errorMessage case final message?)
              _AuthError(key: _error, message: message),
            _AuthSubmit(
              key: const Key('register-submit'),
              title: 'Daftar & Masuk',
              busy: busy,
              onPressed: _favoritePet == null ? null : _submit,
            ),
            _AuthSwitch(
              label: 'Sudah punya akun?',
              action: 'Masuk',
              buttonKey: const Key('back-to-login'),
              onPressed: busy ? null : () => Navigator.of(context).pop(),
            ),
          ],
        ),
      );
    },
  );
}

void _showError(GlobalKey key) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final context = key.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(context, alignment: .72);
    }
  });
}

class _AuthPage extends StatelessWidget {
  const _AuthPage({
    required this.title,
    required this.description,
    required this.children,
    this.compact = false,
    this.showBack = false,
    this.onBack,
  });

  final String title;
  final String description;
  final List<Widget> children;
  final bool compact;
  final bool showBack;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: const SystemUiOverlayStyle(
      statusBarColor: _cream,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: _surface,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: Scaffold(
      backgroundColor: _surface,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 510),
          child: ColoredBox(
            color: _surface,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final horizontal = constraints.maxWidth < 360 ? 22.0 : 30.0;
                return AutofillGroup(
                  onDisposeAction: AutofillContextAction.cancel,
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _AuthHero(
                            compact: compact,
                            showBack: showBack,
                            onBack: onBack,
                          ),
                          SafeArea(
                            top: false,
                            minimum: EdgeInsets.fromLTRB(
                              horizontal,
                              8,
                              horizontal,
                              20,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text(
                                    title,
                                    style: TextStyle(
                                      color: _text,
                                      fontSize: constraints.maxWidth < 360
                                          ? 28
                                          : 33,
                                      letterSpacing: -.9,
                                      fontWeight: FontWeight.w700,
                                      height: 1.12,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  description,
                                  style: const TextStyle(
                                    color: _muted,
                                    fontSize: 14,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                ...children,
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}

class _AuthHero extends StatelessWidget {
  const _AuthHero({required this.compact, required this.showBack, this.onBack});

  final bool compact;
  final bool showBack;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final topInset = MediaQuery.paddingOf(context).top;
      final photoSize = (width * (compact ? .48 : .62)).clamp(
        132.0,
        compact ? 215.0 : 292.0,
      );
      final height = topInset + photoSize * (compact ? 1.02 : 1.10);
      return SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _HeroWave())),
            Positioned(
              right: 4,
              bottom: compact ? -3 : 4,
              width: photoSize,
              height: photoSize,
              child: Image.asset(
                'assets/images/auth_kitten.webp',
                fit: BoxFit.contain,
                excludeFromSemantics: true,
                errorBuilder: (context, error, stack) =>
                    const Icon(Icons.pets, color: _text, size: 72),
              ),
            ),
            Positioned(
              top: topInset + 10,
              left: 18,
              child: Row(
                children: [
                  if (showBack) ...[
                    IconButton(
                      tooltip: 'Kembali ke halaman masuk',
                      color: _text,
                      onPressed: onBack,
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const SizedBox(width: 4),
                  ],
                  const Icon(Icons.pets, size: 24, color: _text),
                  const SizedBox(width: 8),
                  const Text(
                    'PetCare',
                    style: TextStyle(
                      color: _text,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.7,
                    ),
                  ),
                ],
              ),
            ),
            if (!compact)
              Positioned(
                left: 26,
                bottom: 51,
                width: width * .34,
                child: const Text(
                  'Rawat\nhewanmu',
                  style: TextStyle(
                    color: _text,
                    fontSize: 18,
                    height: 1.13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _HeroWave extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..lineTo(w, 0)
      ..lineTo(w, h * .74)
      ..cubicTo(w * .83, h * .84, w * .68, h * 1.01, w * .47, h * .93)
      ..cubicTo(w * .27, h * .85, w * .16, h * .73, 0, h * .86)
      ..close();
    canvas.drawPath(path, Paint()..color = _cream);
  }

  @override
  bool shouldRepaint(covariant _HeroWave oldDelegate) => false;
}

const _fieldTextStyle = TextStyle(
  color: _text,
  fontFamily: 'Roboto',
  fontSize: 15,
);

InputDecoration _fieldDecoration(
  IconData icon, {
  String? hint,
  String? label,
  Widget? suffix,
}) {
  const border = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(11)),
    borderSide: BorderSide(color: Color(0xFFEAE8E4)),
  );
  return InputDecoration(
    labelText: label,
    floatingLabelBehavior: FloatingLabelBehavior.never,
    hintText: hint,
    hintStyle: const TextStyle(color: _muted, fontSize: 14),
    filled: true,
    fillColor: _white,
    isDense: true,
    constraints: const BoxConstraints(minHeight: 50),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    border: border,
    enabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: const BorderSide(color: Color(0xFF8B5700), width: 2),
    ),
    prefixIcon: Icon(icon, size: 20, color: _text),
    suffixIcon: suffix,
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: const TextStyle(
              color: _text,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(height: 5),
        child,
      ],
    ),
  );
}

class _AuthField extends StatelessWidget {
  const _AuthField({
    required this.fieldKey,
    required this.label,
    required this.hint,
    required this.controller,
    required this.icon,
    required this.enabled,
    required this.onChanged,
    this.obscure = false,
    this.toggleVisibility,
    this.keyboardType,
    this.capitalization = TextCapitalization.none,
    this.autofillHints,
    this.onSubmitted,
  });

  final Key fieldKey;
  final String label;
  final String hint;
  final TextEditingController controller;
  final IconData icon;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final bool obscure;
  final VoidCallback? toggleVisibility;
  final TextInputType? keyboardType;
  final TextCapitalization capitalization;
  final Iterable<String>? autofillHints;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) => _FieldLabel(
    label: label,
    child: Semantics(
      label: label,
      child: TextField(
        key: fieldKey,
        controller: controller,
        enabled: enabled,
        obscureText: obscure,
        style: _fieldTextStyle,
        cursorColor: _text,
        keyboardType: keyboardType,
        textCapitalization: capitalization,
        autofillHints: autofillHints,
        textInputAction: onSubmitted == null
            ? TextInputAction.next
            : TextInputAction.done,
        onChanged: onChanged,
        onSubmitted: enabled && onSubmitted != null
            ? (_) => onSubmitted!()
            : null,
        decoration: _fieldDecoration(
          icon,
          hint: hint,
          suffix: toggleVisibility == null
              ? null
              : IconButton(
                  tooltip: obscure ? 'Tampilkan $label' : 'Sembunyikan $label',
                  onPressed: enabled ? toggleVisibility : null,
                  color: _text,
                  icon: Icon(
                    obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                  ),
                ),
        ),
      ),
    ),
  );
}

class _AuthError extends StatelessWidget {
  const _AuthError({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          const Icon(Icons.error_outline, size: 18, color: Color(0xFFB3261E)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Color(0xFFB3261E)),
            ),
          ),
        ],
      ),
    ),
  );
}

class _AuthSubmit extends StatelessWidget {
  const _AuthSubmit({
    super.key,
    required this.title,
    required this.busy,
    required this.onPressed,
  });
  final String title;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFFFFAE45),
        foregroundColor: const Color(0xFF342513),
        disabledBackgroundColor: _cream,
        disabledForegroundColor: const Color(0xFF80501C),
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
      child: busy
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFF80501C),
                semanticsLabel: 'Memproses',
              ),
            )
          : Text(title),
    ),
  );
}

class _AuthSwitch extends StatelessWidget {
  const _AuthSwitch({
    required this.label,
    required this.action,
    required this.buttonKey,
    required this.onPressed,
  });
  final String label;
  final String action;
  final Key buttonKey;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(label, style: const TextStyle(color: _muted, fontSize: 14)),
        TextButton(
          key: buttonKey,
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFF8B5700),
            minimumSize: const Size(48, 48),
            overlayColor: const Color(0xFF8B5700),
            textStyle: const TextStyle(
              fontFamily: 'Roboto',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              decoration: TextDecoration.underline,
            ),
          ),
          child: Text(action),
        ),
      ],
    ),
  );
}
