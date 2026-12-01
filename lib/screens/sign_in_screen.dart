import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tealense/theme/app_colors.dart';
import 'package:tealense/services/auth_service.dart';
import 'package:tealense/widgets/auth_shell.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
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
      await AuthService.instance.signIn(
        username: _username.text,
        password: _password.text,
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
      subtitle: "Welcome back. Sign in to continue grading today's intake.",
      activeTab: AuthTab.signIn,
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthField(
                label: 'Username',
                hint: 'ruwan',
                icon: Icons.person_outline,
                controller: _username,
                validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Enter your username' : null,
              ),
              const SizedBox(height: 16),
              AuthField(
                label: 'Password',
                hint: '••••••••',
                icon: Icons.lock_outline,
                controller: _password,
                isPassword: true,
                textInputAction: TextInputAction.done,
                onSubmitted: _submit,
                validator: (v) =>
                (v == null || v.isEmpty) ? 'Enter your password' : null,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _loading
                      ? null
                      : () => Navigator.of(context).pushReplacementNamed('/forgot'),
                  child: Text(
                    'Forgot password?',
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.iconGreen,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              AuthErrorText(_error),
              AuthButton(
                label: 'Sign in to factory',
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