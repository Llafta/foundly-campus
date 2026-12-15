import 'dart:async';

import 'package:flutter/material.dart';

import '../config.dart';
import '../l10n.dart';
import '../services/repository.dart';
import '../theme.dart';
import 'home_screen.dart';

class AuthScreen extends StatefulWidget {
  final Repository? authRepository;

  /// Called when the user explicitly taps "Continue as guest" on the welcome
  /// screen. When provided the caller (AuthGate) handles the transition;
  /// when null the screen manages guest navigation internally.
  final VoidCallback? onContinueAsGuest;

  const AuthScreen({super.key, this.authRepository, this.onContinueAsGuest});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _showWelcome = true;
  bool _guestHome = false;
  bool _guestSession = false;
  int _launchStep = 0;
  Timer? _launchTimer;
  bool _signUp = false;
  String _role = 'Student';
  bool _busy = false;
  bool _obscurePassword = true;
  String? _error;

  Repository get _authRepository => widget.authRepository ?? repo;

  @override
  void initState() {
    super.initState();
    _launchTimer = Timer(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      setState(() => _launchStep = 1);
      _launchTimer = Timer(const Duration(milliseconds: 1200), () {
        if (mounted) setState(() => _launchStep = 2);
      });
    });
  }

  @override
  void dispose() {
    _launchTimer?.cancel();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _showForgotDialog() async {
    if (_authRepository.isDemo) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Demo account access'),
          content: const Text(
            'Demo accounts do not use email recovery. Use a seeded demo account or create a new local account.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      return;
    }

    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => _PasswordResetDialog(
        repository: _authRepository,
        initialEmail: _email.text.trim(),
      ),
    );
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'If the account exists, a reset email has been sent.',
          ),
        ),
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (_signUp) {
        await _authRepository.signUp(
          _name.text.trim(),
          _email.text.trim(),
          _password.text,
          role: _role,
        );
      } else {
        await _authRepository.signIn(
          _email.text.trim(),
          _password.text,
        );
      }
      // AuthGate in main.dart handles successful authentication.
    } on RepoException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Something went wrong: $e');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: const BorderSide(color: AppColors.temuBorder),
    );
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: AppColors.slate, size: 19),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFF7F9FC),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 14,
      ),
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: AppColors.temuCyan, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
    );
  }

  Widget _roleOption(String value) {
    final selected = _role == value;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: _busy ? null : () => setState(() => _role = value),
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEAF5FF) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.temuCyan : AppColors.temuBorder,
          ),
        ),
        child: Row(children: [
          Radio<String>(
            value: value,
            activeColor: AppColors.temuCyan,
            visualDensity: VisualDensity.compact,
          ),
          Flexible(
            child: Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppColors.temuNavy,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ),
        ]),
      ),
    );
  }

  Widget _demoNotice() {
    if (!_authRepository.isDemo) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF9D9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.amber.withValues(alpha: 0.55),
        ),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.science_outlined,
                color: AppColors.navy,
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                'DEMO MODE',
                style: TextStyle(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            'No Firebase connection. Data stays on this device only.',
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Try: rayhan@demo.test / demo1234\n'
            'Other accounts: alafta@demo.test, maha@demo.test',
            style: TextStyle(
              color: AppColors.slate,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _welcomeScreen() {
    const navy = Color(0xFF0B2545);
    const primary = Color(0xFF0061A7);
    const offWhite = Color(0xFFF8FAFC);
    const primaryContainer = Color(0xFFEAF1FF);
    final ready = _launchStep == 2;

    final background = ready
        ? const [Color(0x80EAF1FF), offWhite, offWhite]
        : _launchStep == 0
            ? const [navy, navy, Color(0x660061A7)]
            : const [navy, Color(0x400061A7), navy];
    final title = switch (_launchStep) {
      0 => 'TEMU',
      1 => 'Syncing Nearby Spots',
      _ => 'TEMU',
    };
    final description = switch (_launchStep) {
      0 => 'Connecting to North Campus feed...',
      1 => 'Checking Main Library, North Cafeteria, and Student Union desks.',
      _ =>
        'Your campus Lost & Found hub. Find, verify, and safely return belongings.',
    };

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: background,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 672),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
                child: Column(
                  children: [
                    const Spacer(),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child: Column(
                        key: ValueKey(_launchStep),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 112,
                            height: 112,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: navy,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: ready
                                      ? navy.withValues(alpha: 0.15)
                                      : Colors.white.withValues(alpha: 0.15)),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x33000000),
                                  blurRadius: 18,
                                  offset: Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Image.asset(
                              'assets/images/temu_launch_stitch_logo.png',
                              fit: BoxFit.cover,
                              semanticLabel: 'TEMU app logo',
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: AppText.display(
                              size: ready ? 32 : 24,
                              weight: FontWeight.w700,
                              color: ready ? navy : Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 320),
                            child: Text(
                              description,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: ready
                                    ? const Color(0xFF444749)
                                    : primaryContainer,
                                fontSize: 14,
                                height: 1.45,
                              ),
                            ),
                          ),
                          if (!ready) ...[
                            const SizedBox(height: 30),
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: LinearProgressIndicator(
                                      value: _launchStep == 0 ? 0.48 : 1,
                                      minHeight: 6,
                                      backgroundColor:
                                          Colors.white.withValues(alpha: 0.2),
                                      valueColor: const AlwaysStoppedAnimation(
                                          primaryContainer),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  _launchStep == 0 ? '48%' : '100%',
                                  style: const TextStyle(
                                    color: primaryContainer,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (ready)
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () {
                                if (widget.onContinueAsGuest != null) {
                                  // AuthGate owns the guest transition.
                                  widget.onContinueAsGuest!();
                                } else {
                                  // Standalone / legacy path.
                                  setState(() {
                                    _showWelcome = false;
                                    _guestSession = true;
                                    _guestHome = true;
                                    _signUp = false;
                                    _error = null;
                                  });
                                }
                              },
                              icon: const Icon(Icons.arrow_forward_rounded),
                              label: const Text('Enter Home'),
                              style: FilledButton.styleFrom(
                                backgroundColor: primary,
                                foregroundColor: Colors.white,
                                minimumSize: const Size.fromHeight(52),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'North Campus • Verified Student Access',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF444749),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      )
                    else
                      Text(
                        _launchStep == 0
                            ? 'Campus Lost & Found Network'
                            : 'Verifying campus trust network',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: primaryContainer,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_showWelcome) return _welcomeScreen();
    if (_guestHome) {
      return HomeScreen(
        isGuest: true,
        onSignIn: (createAccount) => setState(() {
          _guestHome = false;
          _guestSession = true;
          _signUp = createAccount;
          _error = null;
        }),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      body: Container(
        color: AppColors.offWhite,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
                        decoration: const BoxDecoration(
                          color: AppColors.temuNavy,
                          borderRadius: BorderRadius.all(Radius.circular(22)),
                        ),
                        child: Column(children: [
                          Row(children: [
                            IconButton(
                              tooltip:
                                  _guestSession ? 'Back to Guest Home' : 'Back',
                              onPressed: _guestSession
                                  ? () => setState(() => _guestHome = true)
                                  : null,
                              icon: const Icon(Icons.arrow_back_rounded,
                                  color: Colors.white),
                            ),
                            const Spacer(),
                            const Text('North Campus',
                                style: TextStyle(
                                    color: AppColors.temuCyan,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600)),
                          ]),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                            child: Image.asset(
                              'assets/images/TEMU Orbit Emblem Header.png',
                              width: 276,
                              height: 82,
                              fit: BoxFit.contain,
                              semanticLabel: 'TEMU',
                            ),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 14),

                      // AUTH CARD
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow
                              .withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color:
                                AppColors.outlineVariant.withValues(alpha: 0.4),
                          ),
                          boxShadow: AppColors.cardShadow,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _signUp
                                  ? AppStrings.of(context).lost == 'Lost' ? 'Create TEMU Account' : 'Buat Akun TEMU'
                                  : AppStrings.of(context).lost == 'Lost' ? 'Sign In to TEMU' : 'Masuk ke TEMU',
                              style: AppText.display(
                                  size: 20, weight: FontWeight.w700),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              _signUp
                                  ? 'Verify your campus email to save reports and get match alerts.'
                                  : 'Access your saved reports, claim requests, and handover codes.',
                              style: const TextStyle(
                                  color: AppColors.slate,
                                  fontSize: 12,
                                  height: 1.4),
                            ),
                            const SizedBox(height: 16),
                            if (_signUp) ...[
                              TextFormField(
                                controller: _name,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                decoration: _inputDecoration(
                                  label: AppStrings.of(context).fullName,
                                  icon: Icons.person_outline,
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().length < 2)
                                        ? 'Enter your name'
                                        : null,
                              ),
                              const SizedBox(height: 15),
                            ],
                            if (_signUp) ...[
                              const SizedBox(height: 15),
                              Text(AppStrings.of(context).accountType,
                                  style: TextStyle(
                                      color: AppColors.slate,
                                      fontWeight: FontWeight.w600)),
                              RadioGroup<String>(
                                groupValue: _role,
                                onChanged: (value) {
                                  if (!_busy && value != null) {
                                    setState(() => _role = value);
                                  }
                                },
                                child: Row(children: [
                                  Expanded(child: _roleOption('Student')),
                                  const SizedBox(width: 8),
                                  Expanded(child: _roleOption('Staff')),
                                ]),
                              ),
                            ],
                            TextFormField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              decoration: _inputDecoration(
                                label: AppStrings.of(context).campusEmail,
                                icon: Icons.email_outlined,
                              ),
                              validator: (v) => (v == null ||
                                      !v.contains('@') ||
                                      !v.contains('.'))
                                  ? AppStrings.of(context).invalidEmail
                                  : null,
                            ),
                            const SizedBox(height: 15),
                            TextFormField(
                              controller: _password,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              decoration: _inputDecoration(
                                label: AppStrings.of(context).password,
                                icon: Icons.lock_outline,
                                suffixIcon: IconButton(
                                  onPressed: () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: AppColors.slate,
                                  ),
                                ),
                              ),
                              validator: (v) => (v == null || v.length < 6)
                                  ? 'At least 6 characters'
                                  : null,
                            ),
                            if (!_signUp) ...[
                              const SizedBox(height: 6),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: _busy ? null : _showForgotDialog,
                                  child: Text(
                                    AppStrings.of(context).forgotPassword,
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ),
                            ],
                            if (_error != null) ...[
                              const SizedBox(height: 15),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFEEEE),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _error!,
                                  style: const TextStyle(
                                    color: Colors.redAccent,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            SizedBox(
                              height: 54,
                              child: FilledButton(
                                onPressed: _busy ? null : _submit,
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.temuCyan,
                                  disabledBackgroundColor:
                                      AppColors.temuCyan.withValues(alpha: 0.5),
                                  shape: const StadiumBorder(),
                                ),
                                child: _busy
                                    ? const SizedBox(
                                        width: 21,
                                        height: 21,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        _signUp
                                            ? AppStrings.of(context).createAccount
                                            : '${AppStrings.of(context).signIn} →',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      Center(
                        child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                  _signUp
                                      ? AppStrings.of(context).alreadyHaveAccount
                                      : AppStrings.of(context).newToTemu,
                                  style: const TextStyle(
                                      color: AppColors.slate, fontSize: 13)),
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => setState(() {
                                          _signUp = !_signUp;
                                          _error = null;
                                          _formKey.currentState?.reset();
                                        }),
                                child: Text(
                                    _signUp ? AppStrings.of(context).signIn : AppStrings.of(context).createAccount),
                              ),
                            ]),
                      ),

                      const SizedBox(height: 8),

                      _demoNotice(),

                      const SizedBox(height: 22),

                      const Text(
                        'Lost something? Found something?\n'
                        'Let’s bring it back together.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.slate,
                          fontSize: 13,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PasswordResetDialog extends StatefulWidget {
  final Repository repository;
  final String initialEmail;

  const _PasswordResetDialog({
    required this.repository,
    required this.initialEmail,
  });

  @override
  State<_PasswordResetDialog> createState() => _PasswordResetDialogState();
}

class _PasswordResetDialogState extends State<_PasswordResetDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _email =
      TextEditingController(text: widget.initialEmail);
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.repository.sendPasswordResetEmail(_email.text);
      if (mounted) Navigator.of(context).pop(true);
    } on RepoException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Reset account access'),
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'We’ll email a password reset link if the account exists.',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  labelText: 'Campus Email',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null ||
                        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch(value.trim())
                    ? 'Enter a valid email address.'
                    : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _sending ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _sending ? null : _send,
            child: Text(_sending ? 'Sending…' : 'Send reset link'),
          ),
        ],
      );
}
