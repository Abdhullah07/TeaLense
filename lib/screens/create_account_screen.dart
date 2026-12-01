import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tealense/theme/app_colors.dart';
import 'package:tealense/services/auth_service.dart';
import 'package:tealense/widgets/auth_shell.dart';

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _factory = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _recovery = TextEditingController();
  bool _loading = false;
  String? _error;

  // 3-20 characters: letters, numbers, dot, underscore, hyphen.
  // Must start and end with a letter or number.
  static final _usernamePattern = RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9._-]{1,18}[a-zA-Z0-9]$');

  @override
  void dispose() {
    _factory.dispose();
    _username.dispose();
    _password.dispose();
    _recovery.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await AuthService.instance.signUp(
        factoryName: _factory.text,
        username: _username.text,
        password: _password.text,
        recoveryEmail: _recovery.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/home');
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      subtitle: 'Register your factory and create an intake account in seconds.',
      activeTab: AuthTab.createAccount,
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthField(
                label: 'Factory name',
                hint: 'Kandy Tea Factory',
                icon: Icons.factory_outlined,
                controller: _factory,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Enter your factory name'
                    : null,
              ),
              const SizedBox(height: 16),
              AuthField(
                label: 'Username',
                hint: 'ruwan',
                icon: Icons.person_outline,
                controller: _username,
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.isEmpty) return 'Choose a username';
                  if (!_usernamePattern.hasMatch(value) ||
                      value.contains('..')) {
                    return '3-20 letters, numbers, . _ - (no spaces)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              AuthField(
                label: 'Password',
                hint: '••••••••',
                icon: Icons.lock_outline,
                controller: _password,
                isPassword: true,
                textInputAction: TextInputAction.next,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Choose a password';
                  if (v.length < 8) return 'At least 8 characters';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              AuthField(
                label: 'Recovery email (optional)',
                hint: 'you@example.com',
                icon: Icons.mail_outline_rounded,
                controller: _recovery,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                onSubmitted: _submit,
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.isEmpty) return null; // optional
                  final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$').hasMatch(value);
                  return ok ? null : 'Enter a valid email address';
                },
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Used only to reset your password if you forget it. Without '
                      'one, a forgotten password cannot be recovered.',
                  style: GoogleFonts.dmSans(
                    fontSize: 11.5,
                    height: 1.4,
                    color: AppColors.muted,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              AuthErrorText(_error),
              AuthButton(
                label: 'Register & continue',
                loading: _loading,
                onPressed: _submit,
              ),
              const SizedBox(height: 18),
              const AuthFootnote(),
            ],
          ),
        ),
      ],
    );
  }
}