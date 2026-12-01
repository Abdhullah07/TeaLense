import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tealense/models/batch_result.dart';
import 'package:tealense/models/dashboard_models.dart';
import 'package:tealense/screens/analyzing_tab.dart';
import 'package:tealense/screens/save_decision_screen.dart';
import 'package:tealense/theme/app_colors.dart';
import 'package:tealense/widgets/batch_actions.dart';
import 'package:tealense/widgets/grade_feature_breakdown.dart';
import 'package:tealense/widgets/leaf_photo_card.dart';

/// Opens the result screen for a batch (full screen, no bottom bar).
///
/// [isNew] is true for a result that has just been analyzed and is not saved
/// yet. Older batches opened from History or Home are already saved.
Future<void> openBatchResult(
    BuildContext context,
    BatchResult result, {
      bool isNew = false,
    }) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => BatchResultScreen(result: result, isNew: isNew),
    ),
  );
}

/// Full-screen analysis shown when Re-analyze is tapped on a result.
/// Runs the model on the same photo again, then shows the new result.
class AnalyzingScreen extends StatelessWidget {
  const AnalyzingScreen({
    super.key,
    required this.result,
    this.isNew = false,
  });

  final BatchResult result;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dashboardBg,
      body: AnalyzingTab(
        active: true,
        photoPath: result.photoPath,
        batchLabel: result.batchLabel,
        supplier: result.supplier,
        onResult: (prediction) {
          final updated = BatchResult.fromPrediction(
            number: result.number,
            supplier: result.supplier,
            location: result.location,
            weightKg: result.weightKg,
            prediction: prediction,
            photoPath: result.photoPath,
          );
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => BatchResultScreen(result: updated, isNew: isNew),
            ),
          );
        },
        onError: (message) {
          final messenger = ScaffoldMessenger.of(context);
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => BatchResultScreen(result: result, isNew: isNew),
            ),
          );
          messenger.showSnackBar(SnackBar(content: Text(message)));
        },
      ),
    );
  }
}

class BatchResultScreen extends StatefulWidget {
  const BatchResultScreen({
    super.key,
    required this.result,
    this.isNew = false,
  });

  final BatchResult result;

  /// True when this result has not been saved to history yet.
  final bool isNew;

  @override
  State<BatchResultScreen> createState() => _BatchResultScreenState();
}

class _BatchResultScreenState extends State<BatchResultScreen> {
  /// The result being shown. Changes when the weight is edited.
  late BatchResult result = widget.result;

  bool get isNew => widget.isNew;

  /// The "⋮" menu (Edit weight / Delete), only for batches saved in history.
  Widget? _menu(BuildContext context) {
    final entry = result.entry;
    if (entry == null) return null;
    return BatchActionsMenu(
      entry: entry,
      // Weight or grade changed: rebuild the result from the saved batch.
      onEdited: (updated) => setState(() {
        result = BatchResult.fromHistory(updated);
      }),
      onDeleted: () => Navigator.of(context).pop(),
      child: const _MenuButton(),
    );
  }

  void _reanalyze(BuildContext context) {
    if (result.photoPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Saved batches can't be analyzed again. Scan a new photo instead.",
          ),
        ),
      );
      return;
    }
    // Runs the model again on the same photo, then shows the new result.
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => AnalyzingScreen(result: result, isNew: isNew),
      ),
    );
  }

  void _save(BuildContext context) {
    if (!isNew) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This result is already saved in history')),
      );
      return;
    }
    // Next: choose what to do with the batch, add notes and save.
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => SaveDecisionScreen(result: result)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dashboardBg,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Header(result: result, trailing: _menu(context)),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
              child: Column(
                children: [
                  LeafPhotoCard(result: result),
                  _RouteCard(result: result),
                  const SizedBox(height: 16),
                  if (result.probabilityRows != null) ...[
                    _ProbabilityCard(result: result),
                    const SizedBox(height: 16),
                  ],
                  for (final note in result.notes) ...[
                    _NoteCard(note: note),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 18),

                  GradeFeatureBreakdown(
                    grade: result.grade,
                  ),

                  const SizedBox(height: 18),
                  const SizedBox(height: 10),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 54,
                          child: OutlinedButton.icon(
                            onPressed: () => _reanalyze(context),
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: Text(
                              'Re-analyze',
                              style: GoogleFonts.dmSans(
                                fontSize: 14,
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
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 54,
                          child: FilledButton.icon(
                            onPressed: () => _save(context),
                            icon: const Icon(Icons.save_outlined, size: 18),
                            label: Text(
                              'Save Result',
                              style: GoogleFonts.dmSans(
                                fontSize: 14,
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
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header: title, score ring, grade pill, gauge
// ---------------------------------------------------------------------------

class _MenuButton extends StatelessWidget {
  const _MenuButton();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.more_vert_rounded, color: Colors.white, size: 20),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.result, this.trailing});

  final BatchResult result;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final grade = result.grade;

    return Container(
      width: double.infinity,
      color: AppColors.header,
      padding: EdgeInsets.fromLTRB(
        18,
        MediaQuery.of(context).padding.top + 14,
        18,
        22,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Material(
                color: Colors.white.withValues(alpha: 0.12),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.of(context).pop(),
                  child: const SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI GRADE RESULT',
                      style: GoogleFonts.dmSans(
                        color: AppColors.mint,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.1,
                      ),
                    ),
                    Text(
                      result.batchLabel,
                      style: GoogleFonts.dmSerifDisplay(
                        color: Colors.white,
                        fontSize: 26,
                        height: 1.15,
                      ),
                    ),
                    Text(
                      result.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSans(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: 124,
            height: 124,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size.square(124),
                  painter: _RingPainter(
                    progress: result.confidence / 100,
                    color: grade.ringColor,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${result.confidence}%',
                      style: GoogleFonts.dmSerifDisplay(
                        color: Colors.white,
                        fontSize: 34,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      result.isCorrected ? 'AI CONFIDENCE' : 'CONFIDENCE',
                      style: GoogleFonts.dmSans(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 9.5,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
            decoration: BoxDecoration(
              color: grade.background,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Text(
              grade.resultLabel,
              style: GoogleFonts.dmSerifDisplay(
                color: grade.foreground,
                fontSize: 17,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            result.isCorrected
                ? 'AI predicted ${result.aiGrade.label} · corrected by grader'
                : (result.gradeSource == 'confirmed'
                ? 'Predicted by ${result.modelName} · confirmed by grader'
                : 'Predicted by ${result.modelName}'),
            style: GoogleFonts.dmSans(
              color: Colors.white.withValues(alpha: 0.65),
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 18),
          _GradeGauge(grade: grade),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  static const _stroke = 9.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(_stroke / 2);

    final track = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke;
    canvas.drawArc(rect, 0, 2 * math.pi, false, track);

    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.color != color;
}

/// Reject / Low / Medium / High bar with the predicted grade highlighted.
class _GradeGauge extends StatelessWidget {
  const _GradeGauge({required this.grade});

  final Grade grade;

  static const _labels = ['REJECT', 'LOW', 'MEDIUM', 'HIGH'];

  @override
  Widget build(BuildContext context) {
    final active = 3 - grade.index; // 0 = Reject ... 3 = High

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Row(
            children: [
              for (var i = 0; i < 4; i++)
                Expanded(
                  child: Container(
                    height: 14,
                    margin: EdgeInsets.only(right: i < 3 ? 2 : 0),
                    color: i == active
                        ? Colors.white.withValues(alpha: 0.95)
                        : Colors.white.withValues(alpha: 0.2),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < 4; i++)
              Expanded(
                child: Text(
                  _labels[i],
                  textAlign: i == 0
                      ? TextAlign.left
                      : (i == 3 ? TextAlign.right : TextAlign.center),
                  style: GoogleFonts.dmSans(
                    fontSize: 9.5,
                    letterSpacing: 1,
                    fontWeight: i == active ? FontWeight.w700 : FontWeight.w500,
                    color: Colors.white.withValues(
                      alpha: i == active ? 0.95 : 0.55,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Body cards
// ---------------------------------------------------------------------------

class _RouteCard extends StatelessWidget {
  const _RouteCard({required this.result});

  final BatchResult result;

  @override
  Widget build(BuildContext context) {
    final grade = result.grade;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: grade.background,
              shape: BoxShape.circle,
            ),
            child: Icon(result.routeIcon, size: 20, color: grade.foreground),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.routeTitle,
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  result.routeDescription,
                  style: GoogleFonts.dmSans(
                    fontSize: 12.5,
                    height: 1.4,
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

/// The model's real probability for each grade.
class _ProbabilityCard extends StatelessWidget {
  const _ProbabilityCard({required this.result});

  final BatchResult result;

  @override
  Widget build(BuildContext context) {
    final rows = result.probabilityRows;
    if (rows == null) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Class probabilities',
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 20,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'How likely the model thinks each grade is for this photo.',
            style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            _ProbabilityBar(row: rows[i], highlighted: rows[i].grade == result.aiGrade),
          ],
        ],
      ),
    );
  }
}

class _ProbabilityBar extends StatelessWidget {
  const _ProbabilityBar({required this.row, required this.highlighted});

  final ProbabilityRow row;
  final bool highlighted;

  String get _percentText {
    final percent = row.probability * 100;
    if (percent > 0 && percent < 1) return '<1%';
    return '${percent.round()}%';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              row.grade.label,
              style: GoogleFonts.dmSans(
                fontSize: 12.5,
                fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
                color: AppColors.text,
              ),
            ),
            Text(
              _percentText,
              style: GoogleFonts.dmSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Stack(
            children: [
              Container(height: 6, color: AppColors.adapt(const Color(0xFFD9F5E2))),
              FractionallySizedBox(
                widthFactor: row.probability.clamp(0.0, 1.0),
                child: Container(height: 6, color: row.grade.accent),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.note});

  final ResultNote note;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 3.5, color: note.kind.color),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  note.text,
                  style: GoogleFonts.dmSans(
                    fontSize: 12.5,
                    height: 1.4,
                    color: AppColors.text,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}