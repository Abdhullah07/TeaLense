import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tealense/screens/onboarding_screen.dart';
import 'package:tealense/services/auth_service.dart';
import 'package:tealense/services/training_export.dart';
import 'package:tealense/state/history_store.dart';
import 'package:tealense/theme/app_colors.dart';
import 'package:tealense/theme/theme_controller.dart';

/// Opens the Settings screen (full screen, no bottom bar).
Future<void> openSettings(BuildContext context) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => const SettingsScreen()),
  );
}

const _danger = Color(0xFFD64545);

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    // Pick up a recovery email that was just confirmed.
    AuthService.instance.refresh();
  }

  // ------------------------------------------------------------------ actions

  Future<void> _recoveryEmail() async {
    final messenger = ScaffoldMessenger.of(context);
    final email = await showDialog<String>(
      context: context,
      builder: (_) => const _RecoveryEmailDialog(),
    );
    if (email == null) return;
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 8),
        content: Text(
          'We sent a confirmation link to $email. Open it to finish, then '
              'sign out and sign in again.',
        ),
      ),
    );
  }

  Future<void> _editFactoryName() async {
    final messenger = ScaffoldMessenger.of(context);
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _FactoryNameDialog(initial: AuthService.instance.factoryName),
    );
    if (name == null || name == AuthService.instance.factoryName) return;
    try {
      await AuthService.instance.updateFactoryName(name);
      messenger.showSnackBar(const SnackBar(content: Text('Factory name updated')));
    } on AuthFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _changePassword() async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const _ChangePasswordSheet(),
    );
    if (changed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password changed')),
      );
    }
  }

  Future<void> _exportTrainingData() async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(content: Text('Preparing the photos…')),
    );
    try {
      final count = await TrainingExport.exportZip();
      messenger.hideCurrentSnackBar();
      if (count == 0) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'No reviewed photos yet. Confirm or correct the AI grade on '
                  'the Save & Decide screen first.',
            ),
          ),
        );
      } else if (count == null) {
        messenger.showSnackBar(const SnackBar(content: Text('Export cancelled')));
      } else {
        messenger.showSnackBar(
          SnackBar(content: Text('Saved $count labelled ${count == 1 ? 'photo' : 'photos'}')),
        );
      }
    } catch (e) {
      debugPrint('Training export failed: $e');
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not export the photos. Try again.')),
      );
    }
  }

  Future<void> _clearHistory() async {
    final messenger = ScaffoldMessenger.of(context);
    final count = HistoryStore.instance.totalScans;
    if (count == 0) {
      messenger.showSnackBar(const SnackBar(content: Text('There are no scans to clear')));
      return;
    }
    final confirmed = await _confirm(
      title: 'Clear all scan history?',
      message: 'This permanently deletes all $count saved '
          '${count == 1 ? 'scan' : 'scans'} and their photos. Your suppliers '
          'and account stay as they are. This cannot be undone.',
      action: 'Clear history',
    );
    if (confirmed != true) return;
    try {
      await HistoryStore.instance.clearAll();
      messenger.showSnackBar(const SnackBar(content: Text('Scan history cleared')));
    } catch (e) {
      debugPrint('clearAll failed: $e');
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not clear the history. Try again.')),
      );
    }
  }

  Future<void> _deleteAccount() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final deleted = await showDialog<bool>(
      context: context,
      builder: (_) => const _DeleteAccountDialog(),
    );
    if (deleted != true) return;
    navigator.pushNamedAndRemoveUntil('/signin', (route) => false);
    messenger.showSnackBar(const SnackBar(content: Text('Your account was deleted')));
  }

  Future<void> _signOut() async {
    final navigator = Navigator.of(context);
    await AuthService.instance.signOut();
    navigator.pushNamedAndRemoveUntil('/signin', (route) => false);
  }

  Future<bool?> _confirm({
    required String title,
    required String message,
    required String action,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          title,
          style: GoogleFonts.dmSerifDisplay(fontSize: 20, color: AppColors.text),
        ),
        content: Text(
          message,
          style: GoogleFonts.dmSans(fontSize: 13.5, height: 1.4, color: AppColors.text2),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel', style: GoogleFonts.dmSans(color: AppColors.label)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: _danger,
              foregroundColor: Colors.white,
            ),
            child: Text(action, style: GoogleFonts.dmSans(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dashboardBg,
      body: ListenableBuilder(
        listenable: Listenable.merge([
          AuthService.instance,
          ThemeController.instance,
          HistoryStore.instance,
        ]),
        builder: (context, _) {
          final auth = AuthService.instance;
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Header(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ProfileCard(
                        username: auth.username,
                        factoryName: auth.factoryName,
                        onEdit: _editFactoryName,
                      ),
                      const _SectionLabel('Appearance'),
                      _Section(children: [
                        _Tile(
                          icon: Icons.dark_mode_outlined,
                          title: 'Dark mode',
                          subtitle: 'Easier on the eyes in low light',
                          trailing: Switch(
                            value: AppColors.dark,
                            onChanged: (_) => ThemeController.instance.toggle(),
                            activeTrackColor: AppColors.forest,
                          ),
                          onTap: ThemeController.instance.toggle,
                        ),
                      ]),
                      const _SectionLabel('Security'),
                      _Section(children: [
                        _Tile(
                          icon: Icons.mail_outline_rounded,
                          title: 'Recovery email',
                          subtitle: auth.recoveryEmail == null
                              ? 'Not set. Add one so you can reset a forgotten '
                              'password.'
                              : AuthService.maskEmail(auth.recoveryEmail!),
                          onTap: _recoveryEmail,
                        ),
                        _Tile(
                          icon: Icons.lock_outline_rounded,
                          title: 'Change password',
                          subtitle: 'Choose a new password. You need your '
                              'current one.',
                          onTap: _changePassword,
                        ),
                      ]),
                      const _SectionLabel('Data'),
                      _Section(children: [
                        _Tile(
                          icon: Icons.model_training_rounded,
                          title: 'Export labelled photos',
                          subtitle: '${HistoryStore.instance.reviewedPhotoCount} '
                              'reviewed ${HistoryStore.instance.reviewedPhotoCount == 1 ? 'photo' : 'photos'} '
                              'ready for retraining the AI '
                              '(${HistoryStore.instance.correctedCount} corrected)',
                          onTap: _exportTrainingData,
                        ),
                        _Tile(
                          icon: Icons.history_rounded,
                          title: 'Clear scan history',
                          subtitle: '${HistoryStore.instance.totalScans} saved '
                              '${HistoryStore.instance.totalScans == 1 ? 'scan' : 'scans'}',
                          onTap: _clearHistory,
                        ),
                      ]),
                      const _SectionLabel('About'),
                      _Section(children: [
                        _Tile(
                          icon: Icons.slideshow_rounded,
                          title: 'App tour',
                          subtitle: 'See the quick guide again',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const OnboardingScreen(replay: true),
                            ),
                          ),
                        ),
                        _Tile(
                          icon: Icons.eco_outlined,
                          title: 'TeaLense',
                          subtitle: 'Version 1.0 · AI-powered raw leaf quality grading',
                        ),
                        _Tile(
                          icon: Icons.memory_rounded,
                          title: 'AI model',
                          subtitle: 'MobileNetV2 running on this phone. Grades: '
                              'High, Medium, Low, Reject.',
                        ),
                        const _Tile(
                          icon: Icons.info_outline_rounded,
                          title: 'About the grades',
                          subtitle: 'Grades are predictions from the AI model. '
                              'Check low-confidence results by eye.',
                        ),
                      ]),
                      const SizedBox(height: 22),
                      SizedBox(
                        height: 54,
                        child: OutlinedButton.icon(
                          onPressed: _signOut,
                          icon: const Icon(Icons.logout_rounded, size: 18),
                          label: Text(
                            'Sign out',
                            style: GoogleFonts.dmSans(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            foregroundColor: AppColors.text,
                            side: BorderSide(color: AppColors.divider),
                            shape: const StadiumBorder(),
                          ),
                        ),
                      ),
                      const _SectionLabel('Danger zone'),
                      _Section(children: [
                        _Tile(
                          icon: Icons.delete_forever_outlined,
                          title: 'Delete account',
                          subtitle: 'Permanently deletes your account, suppliers, '
                              'scans and photos.',
                          danger: true,
                          onTap: _deleteAccount,
                        ),
                      ]),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Layout pieces
// ---------------------------------------------------------------------------

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.header,
      padding: EdgeInsets.fromLTRB(
        18,
        MediaQuery.of(context).padding.top + 14,
        18,
        22,
      ),
      child: Row(
        children: [
          Material(
            color: Colors.white.withValues(alpha: 0.12),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Navigator.of(context).pop(),
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ACCOUNT',
                style: GoogleFonts.dmSans(
                  color: AppColors.mint,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Settings',
                style: GoogleFonts.dmSerifDisplay(
                  color: Colors.white,
                  fontSize: 26,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, top: 24, bottom: 10),
      child: Text(
        text.toUpperCase(),
        style: GoogleFonts.dmSans(
          color: AppColors.muted,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, color: AppColors.divider),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? _danger : AppColors.text;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: danger
                  ? AppColors.adapt(const Color(0xFFFFE3E3))
                  : AppColors.adapt(const Color(0xFFD9F5E2)),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 20,
              color: danger ? _danger : AppColors.adapt(const Color(0xFF2F6B4D)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.dmSans(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      height: 1.4,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!]
          else if (onTap != null)
            Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ],
      ),
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: onTap, child: content),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.username,
    required this.factoryName,
    required this.onEdit,
  });

  final String username;
  final String factoryName;
  final VoidCallback onEdit;

  String get _initials {
    final parts = factoryName.trim().split(RegExp(r'\s+'));
    if (parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.adapt(const Color(0xFFD9F5E2)),
              shape: BoxShape.circle,
            ),
            child: Text(
              _initials,
              style: GoogleFonts.dmSans(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppColors.adapt(const Color(0xFF2F6B4D)),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  factoryName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 20,
                    color: AppColors.text,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Signed in as $username',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.muted),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onEdit,
            tooltip: 'Edit factory name',
            icon: Icon(Icons.edit_outlined, color: AppColors.accent, size: 22),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dialogs and sheets
// ---------------------------------------------------------------------------

InputDecoration _fieldDecoration(String label, {Widget? suffix}) {
  OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: BorderSide(color: color, width: width),
  );
  return InputDecoration(
    labelText: label,
    labelStyle: GoogleFonts.dmSans(color: AppColors.label),
    filled: true,
    fillColor: AppColors.fieldFill,
    suffixIcon: suffix,
    enabledBorder: border(AppColors.divider),
    focusedBorder: border(AppColors.iconGreen, 1.5),
    errorBorder: border(AppColors.error),
    focusedErrorBorder: border(AppColors.error, 1.5),
  );
}

class _FactoryNameDialog extends StatefulWidget {
  const _FactoryNameDialog({required this.initial});

  final String initial;

  @override
  State<_FactoryNameDialog> createState() => _FactoryNameDialogState();
}

class _FactoryNameDialogState extends State<_FactoryNameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_name.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        'Factory name',
        style: GoogleFonts.dmSerifDisplay(fontSize: 20, color: AppColors.text),
      ),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _name,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _save(),
          style: GoogleFonts.dmSans(fontSize: 15, color: AppColors.text),
          decoration: _fieldDecoration('Factory name'),
          validator: (v) =>
          (v == null || v.trim().isEmpty) ? 'Enter the factory name' : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cancel', style: GoogleFonts.dmSans(color: AppColors.label)),
        ),
        FilledButton(
          onPressed: _save,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.forest,
            foregroundColor: Colors.white,
          ),
          child: Text('Save', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

class _ChangePasswordSheet extends StatefulWidget {
  const _ChangePasswordSheet();

  @override
  State<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<_ChangePasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _show = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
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
      await AuthService.instance.changePassword(
        currentPassword: _current.text,
        newPassword: _new.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = GoogleFonts.dmSans(fontSize: 15, color: AppColors.text);
    final toggle = IconButton(
      onPressed: () => setState(() => _show = !_show),
      icon: Icon(
        _show ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        color: AppColors.hint,
        size: 20,
      ),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'Change password',
                style: GoogleFonts.dmSerifDisplay(fontSize: 22, color: AppColors.text),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _current,
                obscureText: !_show,
                textInputAction: TextInputAction.next,
                style: style,
                decoration: _fieldDecoration('Current password', suffix: toggle),
                validator: (v) =>
                (v == null || v.isEmpty) ? 'Enter your current password' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _new,
                obscureText: !_show,
                textInputAction: TextInputAction.next,
                style: style,
                decoration: _fieldDecoration('New password'),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Enter a new password';
                  if (v.length < 8) return 'At least 8 characters';
                  if (v == _current.text) return 'Choose a different password';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _confirm,
                obscureText: !_show,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                style: style,
                decoration: _fieldDecoration('Confirm new password'),
                validator: (v) => v != _new.text ? 'The passwords do not match' : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.error_outline_rounded, size: 16, color: AppColors.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _error!,
                        style: GoogleFonts.dmSans(
                          fontSize: 12.5,
                          height: 1.35,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                height: 54,
                child: FilledButton(
                  onPressed: _loading ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.forest,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                  ),
                  child: _loading
                      ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                      : Text(
                    'Change password',
                    style: GoogleFonts.dmSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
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

/// Adds or changes the recovery email. Firebase sends a confirmation link to
/// the new address, and the account switches to it once the link is opened.
class _RecoveryEmailDialog extends StatefulWidget {
  const _RecoveryEmailDialog();

  @override
  State<_RecoveryEmailDialog> createState() => _RecoveryEmailDialogState();
}

class _RecoveryEmailDialogState extends State<_RecoveryEmailDialog> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthService.instance.addRecoveryEmail(
        email: _email.text,
        password: _password.text,
      );
      if (mounted) Navigator.of(context).pop(_email.text.trim());
    } on AuthFailure catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = GoogleFonts.dmSans(fontSize: 15, color: AppColors.text);

    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        'Recovery email',
        style: GoogleFonts.dmSerifDisplay(fontSize: 20, color: AppColors.text),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'We will send a confirmation link to this email. Once you open '
                    'it, you can reset a forgotten password by email. After that, '
                    'sign in with your username as usual.',
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColors.text2,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                enabled: !_loading,
                style: style,
                decoration: _fieldDecoration('Email address'),
                validator: (v) {
                  final value = v?.trim() ?? '';
                  final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$').hasMatch(value);
                  return ok ? null : 'Enter a valid email address';
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                obscureText: true,
                enabled: !_loading,
                style: style,
                decoration: _fieldDecoration('Current password'),
                onFieldSubmitted: (_) => _submit(),
                validator: (v) =>
                (v == null || v.isEmpty) ? 'Enter your password to confirm' : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: GoogleFonts.dmSans(
                    fontSize: 12.5,
                    height: 1.35,
                    color: AppColors.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.of(context).pop(),
          child: Text('Cancel', style: GoogleFonts.dmSans(color: AppColors.label)),
        ),
        FilledButton(
          onPressed: _loading ? null : _submit,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.forest,
            foregroundColor: Colors.white,
          ),
          child: _loading
              ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
          )
              : Text(
            'Send link',
            style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_loading) return;
    if (_password.text.isEmpty) {
      setState(() => _error = 'Enter your password to confirm.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthService.instance.deleteAccount(password: _password.text);
      if (mounted) Navigator.of(context).pop(true);
    } on AuthFailure catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        'Delete your account?',
        style: GoogleFonts.dmSerifDisplay(fontSize: 20, color: AppColors.text),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This permanently deletes your account, all suppliers, all saved '
                'scans and their photos. It cannot be undone. Enter your password '
                'to confirm.',
            style: GoogleFonts.dmSans(fontSize: 13.5, height: 1.4, color: AppColors.text2),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _password,
            obscureText: true,
            enabled: !_loading,
            style: GoogleFonts.dmSans(fontSize: 15, color: AppColors.text),
            decoration: _fieldDecoration('Password'),
            onSubmitted: (_) => _delete(),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: GoogleFonts.dmSans(
                fontSize: 12.5,
                height: 1.35,
                color: AppColors.error,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.of(context).pop(false),
          child: Text('Cancel', style: GoogleFonts.dmSans(color: AppColors.label)),
        ),
        FilledButton(
          onPressed: _loading ? null : _delete,
          style: FilledButton.styleFrom(
            backgroundColor: _danger,
            foregroundColor: Colors.white,
          ),
          child: _loading
              ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
          )
              : Text(
            'Delete account',
            style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}