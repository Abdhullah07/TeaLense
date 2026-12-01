import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tealense/theme/app_colors.dart';

enum AuthTab { signIn, createAccount }

/// Gradient background + logo header + white card + bottom feature chips.
/// Both the Sign in and Create account screens are built on this.
class AuthShell extends StatelessWidget {
  const AuthShell({
    super.key,
    required this.subtitle,
    required this.activeTab,
    required this.children,
  });

  final String subtitle;
  final AuthTab activeTab;
  final List<Widget> children; // content inside the card, below the tab toggle

  void _go(BuildContext context, AuthTab tab) {
    if (tab == activeTab) return;
    Navigator.of(context).pushReplacementNamed(
      tab == AuthTab.signIn ? '/signin' : '/create',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0, 0.45, 1],
            colors: [AppColors.bgTop, AppColors.bgMid, AppColors.bgBottom],
          ),
        ),
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _Header(),
                      const SizedBox(height: 20),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: Text(
                          subtitle,
                          style: GoogleFonts.dmSans(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 16,
                            height: 1.4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      _AuthCard(
                        activeTab: activeTab,
                        onTabChanged: (t) => _go(context, t),
                        children: children,
                      ),
                      const Spacer(),
                      const SizedBox(height: 32),
                      const _FeatureChips(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The logo file shown next to "TeaLense". Must be listed in pubspec.yaml.
const _logoPath = 'assets/icon/tealense_logo1.png';

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          // Logo size: change 76 to make it bigger or smaller.
          width: 76,
          height: 76,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.80),
            borderRadius: BorderRadius.circular(20),
          ),
          // The TeaLense logo (registered in pubspec.yaml under assets).
          child: Image.asset(
            _logoPath,
            fit: BoxFit.cover,
            // Falls back to the leaf icon if the file can't be loaded.
            // The reason is printed in the Run tab.
            errorBuilder: (context, error, stackTrace) {
              debugPrint('Could not load the logo "$_logoPath": $error');
              return Icon(
                Icons.eco_outlined,
                color: Colors.white.withValues(alpha: 0.8),
                size: 28,
              );
            },
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TeaLense',
                style: GoogleFonts.dmSerifDisplay(
                  color: Colors.white,
                  fontSize: 36,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'AI-POWERED RAW LEAF QUALITY GRADING',
                style: GoogleFonts.dmSans(
                  color: AppColors.mint,
                  fontSize: 10.5,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AuthCard extends StatelessWidget {
  const _AuthCard({
    required this.activeTab,
    required this.onTabChanged,
    required this.children,
  });

  final AuthTab activeTab;
  final ValueChanged<AuthTab> onTabChanged;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TabToggle(active: activeTab, onChanged: onTabChanged),
          const SizedBox(height: 22),
          ...children,
        ],
      ),
    );
  }
}

class _TabToggle extends StatelessWidget {
  const _TabToggle({required this.active, required this.onChanged});

  final AuthTab active;
  final ValueChanged<AuthTab> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(40),
      ),
      child: Row(
        children: [
          _TabItem(
            label: 'Sign in',
            selected: active == AuthTab.signIn,
            onTap: () => onChanged(AuthTab.signIn),
          ),
          _TabItem(
            label: 'Create account',
            selected: active == AuthTab.createAccount,
            onTap: () => onChanged(AuthTab.createAccount),
          ),
        ],
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.forest : Colors.transparent,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Text(
            label,
            style: GoogleFonts.dmSans(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.label,
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatureChips extends StatelessWidget {
  const _FeatureChips();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: _Chip(title: 'Instant', subtitle: 'AI grades')),
        SizedBox(width: 10),
        Expanded(child: _Chip(title: 'Supplier', subtitle: 'insights')),
        SizedBox(width: 10),
        Expanded(child: _Chip(title: 'Offline', subtitle: 'friendly')),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.dmSans(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: GoogleFonts.dmSans(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Labelled, pill-shaped text field used on both screens.
class AuthField extends StatefulWidget {
  const AuthField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    this.isPassword = false,
    this.validator,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.keyboardType,
  });

  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final bool isPassword;
  final String? Function(String?)? validator;
  final TextInputAction textInputAction;
  final TextInputType? keyboardType;
  final VoidCallback? onSubmitted;

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  bool _obscure = true;

  OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(30),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            widget.label.toUpperCase(),
            style: GoogleFonts.dmSans(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.1,
              color: AppColors.label,
            ),
          ),
        ),
        TextFormField(
          controller: widget.controller,
          obscureText: widget.isPassword && _obscure,
          validator: widget.validator,
          textInputAction: widget.textInputAction,
          keyboardType: widget.keyboardType,
          onFieldSubmitted: (_) => widget.onSubmitted?.call(),
          autocorrect: false,
          enableSuggestions: !widget.isPassword,
          style: GoogleFonts.dmSans(fontSize: 16, color: AppColors.text),
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: GoogleFonts.dmSans(
              fontSize: 16,
              color: AppColors.hint,
            ),
            filled: true,
            fillColor: AppColors.fieldFill,
            contentPadding: const EdgeInsets.symmetric(vertical: 18),
            prefixIcon: Icon(widget.icon, color: AppColors.iconGreen, size: 22),
            suffixIcon: widget.isPassword
                ? IconButton(
              onPressed: () => setState(() => _obscure = !_obscure),
              icon: Icon(
                _obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: AppColors.hint,
                size: 20,
              ),
            )
                : null,
            enabledBorder: _border(AppColors.fieldBorder),
            focusedBorder: _border(AppColors.iconGreen, 1.5),
            errorBorder: _border(AppColors.error),
            focusedErrorBorder: _border(AppColors.error, 1.5),
          ),
        ),
      ],
    );
  }
}

/// Full-width dark green pill button with a leading icon and loading state.
class AuthButton extends StatelessWidget {
  const AuthButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.forest,
          disabledBackgroundColor: AppColors.forest.withValues(alpha: 0.7),
          foregroundColor: Colors.white,
          shape: const StadiumBorder(),
        ),
        child: loading
            ? const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            color: Colors.white,
          ),
        )
            : Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.eco_outlined, size: 20),
            const SizedBox(width: 10),
            Text(
              label,
              style: GoogleFonts.dmSans(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AuthFootnote extends StatelessWidget {
  const AuthFootnote({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      'Sign in with your username. Add a recovery email so you can reset '
          'a forgotten password.',
      textAlign: TextAlign.center,
      style: GoogleFonts.dmSans(
        fontSize: 12.5,
        height: 1.45,
        color: AppColors.label,
      ),
    );
  }
}

/// Red message shown above the button when sign in or sign up fails.
class AuthErrorText extends StatelessWidget {
  const AuthErrorText(this.message, {super.key});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      alignment: Alignment.topCenter,
      child: message == null
          ? const SizedBox(width: double.infinity)
          : Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline_rounded,
                size: 16, color: AppColors.error),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message!,
                style: GoogleFonts.dmSans(
                  fontSize: 12.5,
                  height: 1.35,
                  color: AppColors.error,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}