import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tealense/models/dashboard_models.dart';
import 'package:tealense/models/history_models.dart';
import 'package:tealense/state/history_store.dart';
import 'package:tealense/theme/app_colors.dart';

enum _BatchAction { edit, correct, delete }

/// A "⋮" style menu for a saved batch: Edit weight, Correct grade and Delete.
///
/// Wrap any widget as [child] (for example a three-dot icon). Tapping it opens
/// the menu. Changes go through [HistoryStore], so the History and Home lists
/// update by themselves.
class BatchActionsMenu extends StatelessWidget {
  const BatchActionsMenu({
    super.key,
    required this.entry,
    required this.child,
    this.onEdited,
    this.onDeleted,
  });

  final HistoryEntry entry;
  final Widget child;

  /// Called with the updated entry after the weight was changed.
  final ValueChanged<HistoryEntry>? onEdited;

  /// Called after the batch was deleted.
  final VoidCallback? onDeleted;

  Future<void> _edit(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final weight = await showDialog<int>(
      context: context,
      builder: (_) => _EditWeightDialog(entry: entry),
    );
    if (weight == null || weight == entry.weightKg) return;

    final updated = HistoryStore.instance.updateWeight(entry, weight);
    onEdited?.call(updated);
    messenger.showSnackBar(const SnackBar(content: Text('Weight updated')));
  }

  /// The grader says what the grade really is. This is saved with the photo,
  /// so it can be used to retrain the model later.
  Future<void> _correct(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final grade = await showDialog<Grade>(
      context: context,
      builder: (_) => _CorrectGradeDialog(entry: entry),
    );
    if (grade == null) return;
    // Nothing to save if the grade is unchanged and was already reviewed.
    if (grade == entry.grade && entry.isReviewed) return;

    final updated = HistoryStore.instance.setGrade(entry, grade);
    onEdited?.call(updated);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          updated.isCorrected
              ? 'Grade corrected to ${grade.label}'
              : 'Grade confirmed as ${grade.label}',
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Delete ${entry.batchLabel}?',
          style: GoogleFonts.dmSerifDisplay(
            fontSize: 20,
            color: AppColors.text,
          ),
        ),
        content: Text(
          '${entry.supplier} · ${entry.date} ${entry.time}\n\n'
              'This removes the batch from History and Recent activity. '
              'It can\'t be undone.',
          style: GoogleFonts.dmSans(
            fontSize: 13.5,
            height: 1.4,
            color: AppColors.text2,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Cancel',
              style: GoogleFonts.dmSans(color: AppColors.label),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB03030),
              foregroundColor: Colors.white,
            ),
            child: Text(
              'Delete',
              style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    HistoryStore.instance.remove(entry);
    onDeleted?.call();
    messenger.showSnackBar(const SnackBar(content: Text('Batch deleted')));
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_BatchAction>(
      tooltip: 'Batch options',
      color: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onSelected: (action) {
        switch (action) {
          case _BatchAction.edit:
            _edit(context);
          case _BatchAction.correct:
            _correct(context);
          case _BatchAction.delete:
            _delete(context);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: _BatchAction.edit,
          child: Row(
            children: [
              Icon(Icons.edit_outlined, size: 18, color: AppColors.text),
              const SizedBox(width: 12),
              Text(
                'Edit weight',
                style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.text),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          value: _BatchAction.correct,
          child: Row(
            children: [
              Icon(Icons.rule_rounded, size: 18, color: AppColors.text),
              const SizedBox(width: 12),
              Text(
                'Correct grade',
                style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.text),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          value: _BatchAction.delete,
          child: Row(
            children: [
              const Icon(
                Icons.delete_outline_rounded,
                size: 18,
                color: Color(0xFFD64545),
              ),
              const SizedBox(width: 12),
              Text(
                'Delete',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  color: const Color(0xFFD64545),
                ),
              ),
            ],
          ),
        ),
      ],
      child: child,
    );
  }
}

/// Lets the grader choose the real grade of a batch.
class _CorrectGradeDialog extends StatefulWidget {
  const _CorrectGradeDialog({required this.entry});

  final HistoryEntry entry;

  @override
  State<_CorrectGradeDialog> createState() => _CorrectGradeDialogState();
}

class _CorrectGradeDialogState extends State<_CorrectGradeDialog> {
  late Grade _selected = widget.entry.grade;

  @override
  Widget build(BuildContext context) {
    final ai = widget.entry.predictedGrade;

    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        'Correct the grade',
        style: GoogleFonts.dmSerifDisplay(fontSize: 20, color: AppColors.text),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${widget.entry.batchLabel} · ${widget.entry.supplier}\n'
                'The AI predicted ${ai.label}. Choose the grade this batch '
                'really has. The photo is saved with your answer to help improve '
                'the model.',
            style: GoogleFonts.dmSans(fontSize: 13, height: 1.4, color: AppColors.text2),
          ),
          const SizedBox(height: 14),
          for (final g in const [Grade.high, Grade.medium, Grade.low, Grade.reject])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: g.background,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                  side: BorderSide(
                    color: _selected == g ? g.foreground : Colors.transparent,
                    width: 1.8,
                  ),
                ),
                child: InkWell(
                  customBorder: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                  onTap: () => setState(() => _selected = g),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            g == ai ? '${g.label} (AI prediction)' : g.label,
                            style: GoogleFonts.dmSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: g.foreground,
                            ),
                          ),
                        ),
                        if (_selected == g)
                          Icon(Icons.check_circle_rounded, size: 18, color: g.foreground),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cancel', style: GoogleFonts.dmSans(color: AppColors.label)),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_selected),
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

class _EditWeightDialog extends StatefulWidget {
  const _EditWeightDialog({required this.entry});

  final HistoryEntry entry;

  @override
  State<_EditWeightDialog> createState() => _EditWeightDialogState();
}

class _EditWeightDialogState extends State<_EditWeightDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _weight =
  TextEditingController(text: widget.entry.weightKg.toString());

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(int.parse(_weight.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: color, width: width),
        );

    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        'Edit weight',
        style: GoogleFonts.dmSerifDisplay(fontSize: 20, color: AppColors.text),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.entry.batchLabel} · ${widget.entry.supplier}',
              style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _weight,
              autofocus: true,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(5),
              ],
              onFieldSubmitted: (_) => _save(),
              style: GoogleFonts.dmSans(fontSize: 16, color: AppColors.text),
              decoration: InputDecoration(
                labelText: 'Weight',
                suffixText: 'kg',
                filled: true,
                fillColor: AppColors.fieldFill,
                enabledBorder: border(AppColors.divider),
                focusedBorder: border(AppColors.iconGreen, 1.5),
                errorBorder: border(AppColors.error),
                focusedErrorBorder: border(AppColors.error, 1.5),
              ),
              validator: (v) {
                final value = v?.trim() ?? '';
                if (value.isEmpty) return 'Enter the weight in kg';
                if (int.parse(value) == 0) return 'Weight must be 1 kg or more';
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Cancel',
            style: GoogleFonts.dmSans(color: AppColors.label),
          ),
        ),
        FilledButton(
          onPressed: _save,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.forest,
            foregroundColor: Colors.white,
          ),
          child: Text(
            'Save',
            style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}