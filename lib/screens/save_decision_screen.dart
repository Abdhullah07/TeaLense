import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tealense/models/batch_result.dart';
import 'package:tealense/models/dashboard_models.dart';
import 'package:tealense/models/history_models.dart';
import 'package:tealense/models/scan_models.dart';
import 'package:tealense/state/history_store.dart';
import 'package:tealense/state/shell_controller.dart';
import 'package:tealense/theme/app_colors.dart';
import 'package:tealense/widgets/app_bottom_bar.dart';
import 'package:tealense/widgets/app_top_bar.dart';

enum IntakeDecision { accept, lowerPrice, reject }

extension on IntakeDecision {
  String get label => switch (this) {
    IntakeDecision.accept => 'Accept batch · Route to premium line',
    IntakeDecision.lowerPrice => 'Accept at lower price',
    IntakeDecision.reject => 'Reject batch · Return to supplier',
  };

  IconData get icon => switch (this) {
    IntakeDecision.accept => Icons.check_rounded,
    IntakeDecision.lowerPrice => Icons.arrow_downward_rounded,
    IntakeDecision.reject => Icons.close_rounded,
  };

  Color get background => switch (this) {
    IntakeDecision.accept => AppColors.adapt(const Color(0xFFDDF8E5)),
    IntakeDecision.lowerPrice => AppColors.adapt(const Color(0xFFFFF1C2)),
    IntakeDecision.reject => AppColors.adapt(const Color(0xFFFFDFDF)),
  };

  Color get foreground => switch (this) {
    IntakeDecision.accept => AppColors.adapt(const Color(0xFF1F6B45)),
    IntakeDecision.lowerPrice => AppColors.adapt(const Color(0xFF7A5A00)),
    IntakeDecision.reject => AppColors.adapt(const Color(0xFF9B1C1C)),
  };
}

/// Shown when Save Result is tapped. Pick a decision, add notes, and save the
/// result to history.
class SaveDecisionScreen extends StatefulWidget {
  const SaveDecisionScreen({super.key, required this.result});

  final BatchResult result;

  @override
  State<SaveDecisionScreen> createState() => _SaveDecisionScreenState();
}

class _SaveDecisionScreenState extends State<SaveDecisionScreen> {
  final _notes = TextEditingController();
  IntakeDecision? _decision;

  /// The grader's answer to "Is the AI right?": the AI's own grade means
  /// "yes", another grade is a correction, null means not reviewed.
  Grade? _review;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  void _save() {
    final decision = _decision;
    if (decision == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a decision first')),
      );
      return;
    }

    final r = widget.result;
    final now = DateTime.now();

    // The final grade is the grader's answer, or the AI's if not reviewed.
    final finalGrade = _review ?? r.aiGrade;
    final source = _review == null
        ? 'ai'
        : (_review == r.aiGrade ? 'confirmed' : 'corrected');

    // TODO: also send this to your real database / backend.
    HistoryStore.instance.add(
      HistoryEntry(
        number: r.number,
        supplier: r.supplier,
        date: ScanDefaults.dateLabel(now),
        time: '${_two(now.hour)}:${_two(now.minute)}',
        location: r.location,
        weightKg: r.weightKg,
        grade: finalGrade,
        aiGrade: r.aiGrade,
        gradeSource: source,
        correctedAtMs: _review == null ? null : now.millisecondsSinceEpoch,
        confidence: r.confidence,
        probabilities: r.probabilities,
        decision: decision.label,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      ),
      photoPath: r.photoPath,
    );

    final messenger = ScaffoldMessenger.of(context);
    ShellController.instance.goTo(0); // Home
    Navigator.of(context).popUntil(ModalRoute.withName('/home'));
    messenger.showSnackBar(
      const SnackBar(content: Text('Saved to history')),
    );
  }

  /// Bottom bar taps: leave this flow and open that tab.
  void _goTab(int tab) {
    ShellController.instance.goTo(tab);
    Navigator.of(context).popUntil(ModalRoute.withName('/home'));
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;

    return Scaffold(
      backgroundColor: AppColors.dashboardBg,
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Header(onBack: () => Navigator.of(context).pop()),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SummaryCard(result: widget.result, gradeOverride: _review),
                  const SizedBox(height: 22),
                  const _SectionLabel('Check the AI grade'),
                  const SizedBox(height: 12),
                  _GradeReview(
                    aiGrade: widget.result.aiGrade,
                    confidence: widget.result.confidence,
                    selected: _review,
                    onChanged: (g) => setState(() => _review = g),
                  ),
                  const SizedBox(height: 22),
                  const _SectionLabel('Decision'),
                  const SizedBox(height: 12),
                  for (final d in IntakeDecision.values) ...[
                    _DecisionTile(
                      decision: d,
                      selected: _decision == d,
                      onTap: () => setState(() => _decision = d),
                    ),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 12),
                  const _SectionLabel('Notes'),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _notes,
                    minLines: 4,
                    maxLines: 6,
                    textCapitalization: TextCapitalization.sentences,
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      color: AppColors.text,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Leaves too coarse, excess moisture…',
                      hintStyle: GoogleFonts.dmSans(
                        fontSize: 14,
                        color: AppColors.hint,
                      ),
                      filled: true,
                      fillColor: AppColors.surface,
                      contentPadding: const EdgeInsets.all(18),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide(color: AppColors.divider),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide(
                          color: AppColors.iconGreen,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton.icon(
                      onPressed: _save,
                      icon: const Icon(Icons.save_outlined, size: 18),
                      label: Text(
                        'Save to database',
                        style: GoogleFonts.dmSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.forest,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      // Hidden while typing so it doesn't ride up above the keyboard.
      bottomNavigationBar: keyboardOpen
          ? null
          : AppBottomBar(
        currentIndex: -1,
        scanActive: true,
        onSelect: _goTab,
        onScan: () => _goTab(7),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.header,
      padding: EdgeInsets.fromLTRB(
        18,
        MediaQuery.of(context).padding.top + 14,
        18,
        20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppTopBar(),
          const SizedBox(height: 20),
          Row(
            children: [
              Material(
                color: Colors.white.withValues(alpha: 0.12),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onBack,
                  child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'INTAKE DECISION',
                    style: GoogleFonts.dmSans(
                      color: AppColors.mint,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Save & Decide',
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
      padding: const EdgeInsets.only(left: 2),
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

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.result, this.gradeOverride});

  final BatchResult result;

  /// The grade the grader chose (shown instead of the AI's grade).
  final Grade? gradeOverride;

  @override
  Widget build(BuildContext context) {
    final grade = gradeOverride ?? result.grade;
    final now = DateTime.now();
    final time =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Container(
            width: 68,
            height: 68,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: grade.background,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Text(
              grade.label,
              style: GoogleFonts.dmSerifDisplay(
                fontSize: 19,
                color: grade.foreground,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.supplier,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${result.batchLabel} · ${result.weightKg} kg',
                  style: GoogleFonts.dmSans(
                    fontSize: 12.5,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${result.confidence}% confidence · ${ScanDefaults.dateLabel(now)} $time',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    fontSize: 11.5,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Is the AI right?" Lets the grader confirm or correct the AI's grade.
/// The answer is saved with the photo, which can be used to retrain the model.
class _GradeReview extends StatelessWidget {
  const _GradeReview({
    required this.aiGrade,
    required this.confidence,
    required this.selected,
    required this.onChanged,
  });

  final Grade aiGrade;
  final int confidence;
  final Grade? selected;
  final ValueChanged<Grade?> onChanged;

  @override
  Widget build(BuildContext context) {
    final agreed = selected == aiGrade;
    const all = [Grade.high, Grade.medium, Grade.low, Grade.reject];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'The AI says ${aiGrade.label} ($confidence% sure). Is that right?',
            style: GoogleFonts.dmSans(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Your answer is saved with the photo and helps improve the AI.',
            style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 14),
          _ReviewChip(
            label: 'Yes, ${aiGrade.label} is correct',
            icon: Icons.check_rounded,
            grade: aiGrade,
            selected: agreed,
            onTap: () => onChanged(agreed ? null : aiGrade),
          ),
          const SizedBox(height: 14),
          Text(
            'No, the correct grade is:',
            style: GoogleFonts.dmSans(fontSize: 12.5, color: AppColors.text2),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final g in all)
                if (g != aiGrade)
                  _ReviewChip(
                    label: g.label,
                    icon: Icons.edit_outlined,
                    grade: g,
                    selected: selected == g,
                    onTap: () => onChanged(selected == g ? null : g),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReviewChip extends StatelessWidget {
  const _ReviewChip({
    required this.label,
    required this.icon,
    required this.grade,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Grade grade;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: grade.background,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? grade.foreground : Colors.transparent,
          width: 1.8,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? Icons.check_circle_rounded : icon,
                size: 17,
                color: grade.foreground,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: grade.foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DecisionTile extends StatelessWidget {
  const _DecisionTile({
    required this.decision,
    required this.selected,
    required this.onTap,
  });

  final IntakeDecision decision;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: decision.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(
          color: selected ? decision.foreground : Colors.transparent,
          width: 1.8,
        ),
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
        ),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          child: Row(
            children: [
              Icon(decision.icon, size: 18, color: decision.foreground),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  decision.label,
                  style: GoogleFonts.dmSans(
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: decision.foreground,
                  ),
                ),
              ),
              if (selected)
                Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: decision.foreground,
                ),
            ],
          ),
        ),
      ),
    );
  }
}