import 'package:flutter/material.dart';

import '../config.dart';
import '../services/repository.dart';
import '../theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _showWelcome = true;
  bool _signUp = false;
  String _role = 'Student';
  bool _busy = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _showForgotDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset account access'),
        content: Text(
          repo.isDemo
              ? 'Demo mode uses local accounts such as rayhan@demo.test (password: demo1234).'
              : 'Enter your registered campus email when signing in, or contact campus IT / support@foundly.app to reset your password.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (_signUp) {
        await repo.signUp(
          _name.text.trim(),
          _email.text.trim(),
          _password.text,
          role: _role,
        );
      } else {
        await repo.signIn(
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
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(
        icon,
        color: AppColors.slate,
        size: 21,
      ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.canvas,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 17,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: AppColors.navy,
          width: 1.6,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: Colors.redAccent,
          width: 1.5,
        ),
      ),
    );
  }

  Widget _demoNotice() {
    if (!repo.isDemo) return const SizedBox.shrink();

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

  Widget _welcomeScreen() => Scaffold(
        body: Container(
          decoration: const BoxDecoration(color: AppColors.darkNavy),
          child: Stack(
            children: [
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 28, 28, 26),
                  child: Column(
                    children: [
                      const Spacer(flex: 2),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(32),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Image.asset(
                          'assets/images/temu_symbol.png',
                          width: 96,
                          height: 96,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Temu',
                        style: AppText.display(
                          size: 44,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Lost. Found. Reunited.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Verified ownership & safe campus handover.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 13,
                        ),
                      ),
                      const Spacer(flex: 3),
                      SizedBox(
                        width: double.infinity,
                        height: 58,
                        child: FilledButton(
                          onPressed: () => setState(() {
                            _showWelcome = false;
                            _signUp = false;
                            _error = null;
                          }),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.darkNavy,
                            shape: const StadiumBorder(),
                          ),
                          child: const Text(
                            'Get Started',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (_showWelcome) return _welcomeScreen();
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      body: Container(
        color: AppColors.offWhite,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Find your things.',
                              style: AppText.display(
                                  size: 30, weight: FontWeight.w700),
                            ),
                            Text(
                              "Let's reunite them!",
                              style: AppText.display(
                                size: 30,
                                weight: FontWeight.w700,
                                color: AppColors.darkNavy,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              "The campus lost-and-found that turns 'oh no' into 'there it is!'",
                              style: TextStyle(
                                  color: AppColors.onSurfaceVariant,
                                  fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 168,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 186,
                              height: 144,
                              decoration: BoxDecoration(
                                color: AppColors.cyanTint,
                                borderRadius: BorderRadius.circular(90),
                              ),
                            ),
                            Image.asset(
                              'assets/mascot/Penguin2_001_r1_c1.png',
                              height: 160,
                              fit: BoxFit.contain,
                            ),
                          ],
                        ),
                      ),

                      // AUTH CARD
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow
                              .withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(24),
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
                              _signUp ? 'Create account' : 'Login Here',
                              style: AppText.display(
                                  size: 24, weight: FontWeight.w700),
                            ),

                            if (_signUp) ...[
                              const SizedBox(height: 6),
                              const Text(
                                'Join the campus community and reunite lost items.',
                                style: TextStyle(
                                    color: AppColors.slate,
                                    fontSize: 14,
                                    height: 1.5),
                              ),
                            ],

                            const SizedBox(height: 24),

                            // LOGIN / REGISTER SELECTOR
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppColors.canvas,
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: Row(
                                children: [
                                  _tabButton(
                                    label: 'Sign in',
                                    selected: !_signUp,
                                    onTap: () {
                                      setState(() {
                                        _signUp = false;
                                        _error = null;
                                      });
                                    },
                                  ),
                                  _tabButton(
                                    label: 'Create account',
                                    selected: _signUp,
                                    onTap: () {
                                      setState(() {
                                        _signUp = true;
                                        _error = null;
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 22),

                            if (_signUp) ...[
                              TextFormField(
                                controller: _name,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                decoration: _inputDecoration(
                                  label: 'Display name',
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
                              Text('Account type',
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
                                child: const Column(
                                  children: [
                                    RadioListTile<String>(
                                      contentPadding: EdgeInsets.zero,
                                      title: Text('Student'),
                                      value: 'Student',
                                    ),
                                    RadioListTile<String>(
                                      contentPadding: EdgeInsets.zero,
                                      title: Text('Staff'),
                                      value: 'Staff',
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            TextFormField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              decoration: _inputDecoration(
                                label: 'Email address',
                                icon: Icons.email_outlined,
                              ),
                              validator: (v) => (v == null ||
                                      !v.contains('@') ||
                                      !v.contains('.'))
                                  ? 'Enter a valid email'
                                  : null,
                            ),

                            const SizedBox(height: 15),

                            TextFormField(
                              controller: _password,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              decoration: _inputDecoration(
                                label: 'Password',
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
                                  child: const Text(
                                    'Forgot Details?',
                                    style: TextStyle(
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

                            const SizedBox(height: 22),

                            SizedBox(
                              height: 54,
                              child: FilledButton(
                                onPressed: _busy ? null : _submit,
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF0096FF),
                                  disabledBackgroundColor:
                                      const Color(0xFF0096FF)
                                          .withValues(alpha: 0.5),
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
                                            ? 'Create account'
                                            : 'Sign In →',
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

  Widget _tabButton({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: _busy ? null : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            color: selected ? AppColors.navy : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.slate,
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
