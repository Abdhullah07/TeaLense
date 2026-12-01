import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tealense/services/auth_service.dart';
import 'package:tealense/theme/app_colors.dart';
import 'package:tealense/widgets/auth_shell.dart';

/// "Forgot password": enter the username, and a reset link is sent to the
/// account's recovery email. The link opens a page where a new password is
/// chosen. Accounts without a recovery email cannot be reset this way.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

enum _Outcome { none, sent, noEmail }

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  bool _loading = false;
  String? _error;
  _Outcome _outcome = _Outcome.none;
  String? _maskedEmail;

  @override
  void dispose() {
    _username.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _outcome = _Outcome.none;
    });

    try {
      final masked = await AuthService.instance.sendPasswordReset(_username.text);
      if (!mounted) return;
      setState(() {
        _maskedEmail = masked;
        _outcome = masked == null ? _Outcome.noEmail : _Outcome.sent;
      });
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _backToSignIn() => Navigator.of(context).pushReplacementNamed('/signin');

  Widget _notice({
    required IconData icon,
    required Color color,
    required String text,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.fieldBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.dmSans(
                fontSize: 12.5,
                height: 1.45,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      subtitle: 'Forgot your password? Enter your username and we will send '
          'a reset link to your recovery email.',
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
                textInputAction: TextInputAction.done,
                onSubmitted: _submit,
                validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Enter your username' : null,
              ),
              const SizedBox(height: 20),
              if (_outcome == _Outcome.sent)
                _notice(
                  icon: Icons.mark_email_read_outlined,
                  color: AppColors.iconGreen,
                  text: 'We sent a reset link to $_maskedEmail. Open it, choose '
                      'a new password, then come back and sign in. Check your '
                      'spam folder if you do not see it.',
                ),
              if (_outcome == _Outcome.noEmail)
                _notice(
                  icon: Icons.info_outline_rounded,
                  color: AppColors.muted,
                  text: 'This account has no recovery email, so its password '
                      'cannot be reset here. If you still remember it, you can '
                      'change it in Settings after signing in. Otherwise you '
                      'will need to create a new account.',
                ),
              AuthErrorText(_error),
              AuthButton(
                label: _outcome == _Outcome.sent ? 'Send again' : 'Send reset link',
                loading: _loading,
                onPressed: _submit,
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: _loading ? null : _backToSignIn,
                child: Text(
                  'Back to sign in',
                  style: GoogleFonts.dmSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.iconGreen,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}