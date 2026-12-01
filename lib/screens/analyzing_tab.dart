import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tealense/models/scan_models.dart';
import 'package:tealense/services/grade_classifier.dart';
import 'package:tealense/theme/app_colors.dart';
import 'package:tealense/widgets/app_top_bar.dart';

/// Shown while the AI model works on the photo.
///
/// The model runs for real on the phone (see services/grade_classifier.dart).
/// The four steps on screen are a progress display: the first three move on a
/// short timer, and the last one ("CNN grade prediction") stays running until
/// the model has really finished.
/// 
class AnalyzingTab extends StatefulWidget {
  const AnalyzingTab({
    super.key,
    required this.active,
    required this.photoPath,
    required this.onResult,
    required this.onError,
    this.batchLabel,
    this.supplier,
  });

  /// Batch shown in the header. Defaults to the new scan's batch.
  final String? batchLabel;
  final String? supplier;

  /// True while this screen is the one on screen. The analysis only runs then.
  final bool active;

  /// The photo to grade.
  final String? photoPath;

  /// Called with the model's prediction when everything is finished.
  final ValueChanged<GradePrediction> onResult;

  /// Called with a message to show the user if the photo can't be graded.
  final ValueChanged<String> onError;

  @override
  State<AnalyzingTab> createState() => _AnalyzingTabState();
}

class _AnalyzingTabState extends State<AnalyzingTab> {
  static const _steps = [
    'Colour analysis',
    'Texture recognition',
    'Shape & size detection',
    'CNN grade prediction',
  ];

  static const _subtitles = [
    'Preparing the photo',
    'Reading the leaf surface',
    'Fitting the image for the model',
    'Running MobileNetV2 on your phone',
  ];

  static const _stepDuration = Duration(milliseconds: 900);
  static const _lastStep = 3;

  Timer? _timer;

  /// Index of the step that is running now.
  /// Equals `_steps.length` once every step is done.
  int _step = 0;

  GradePrediction? _prediction;
  bool _finishing = false;

  /// Changes for every new analysis, so a late result from an old one is ignored.
  int _run = 0;

  @override
  void initState() {
    super.initState();
    if (widget.active) _begin();
  }

  @override
  void didUpdateWidget(covariant AnalyzingTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _begin();
    } else if (!widget.active && oldWidget.active) {
      _stop();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _stop() {
    _run++; // ignore anything still running
    _timer?.cancel();
    _prediction = null;
    _finishing = false;
    _step = 0;
  }

  void _begin() {
    _stop();
    final run = _run;
    _timer = Timer.periodic(_stepDuration, (_) {
      if (!mounted || run != _run) return;
      if (_step < _lastStep) setState(() => _step++);
      _tryFinish();
    });
    _classify(run);
  }

  Future<void> _classify(int run) async {
    final path = widget.photoPath;
    if (path == null) {
      _fail(run, 'There is no photo to analyze. Please take or choose one.');
      return;
    }
    try {
      final prediction = await GradeClassifier.instance.classify(path);
      if (!mounted || run != _run) return;
      _prediction = prediction;
      _tryFinish();
    } on ClassifierException catch (e) {
      _fail(run, e.message);
    } catch (e) {
      debugPrint('Analysis failed: $e');
      _fail(run, 'Something went wrong while analyzing the photo.');
    }
  }

  void _fail(int run, String message) {
    if (!mounted || run != _run) return;
    _timer?.cancel();
    widget.onError(message);
  }

  /// Finish once the model has an answer AND the last step has been reached.
  void _tryFinish() {
    final prediction = _prediction;
    if (prediction == null || _finishing || _step < _lastStep) return;
    _finishing = true;
    _timer?.cancel();
    setState(() => _step = _steps.length);
    final run = _run;
    // Let the 100% state show for a moment, then continue.
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted && widget.active && run == _run) {
        widget.onResult(prediction);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final finished = _step >= _steps.length;
    final title = finished ? 'Analysis complete' : _steps[_step];
    final subtitle = finished ? 'Preparing your result…' : _subtitles[_step];
    final progress = _step / _steps.length;

    return ColoredBox(
      color: AppColors.dashboardBg,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Header(
              batchLabel: widget.batchLabel ?? ScanDefaults.batchLabel,
              supplier: widget.supplier ?? ScanDefaults.supplier,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 30, 20, 24),
              child: Column(
                children: [
                  _Spinner(finished: finished),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 22,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 28),
                  _ProgressBar(progress: progress),
                  const SizedBox(height: 16),
                  for (var i = 0; i < _steps.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    _StepRow(
                      name: _steps[i],
                      status: i < _step
                          ? _StepStatus.done
                          : (i == _step
                          ? _StepStatus.running
                          : _StepStatus.queued),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.batchLabel, required this.supplier});

  final String batchLabel;
  final String supplier;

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
          const SizedBox(height: 22),
          Text(
            'PROCESSING',
            style: GoogleFonts.dmSans(
              color: AppColors.mint,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Analyzing batch…',
            style: GoogleFonts.dmSerifDisplay(
              color: Colors.white,
              fontSize: 28,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$batchLabel · $supplier',
            style: GoogleFonts.dmSans(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner({required this.finished});

  final bool finished;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 60,
      height: 60,
      child: finished
          ? Container(
        decoration: BoxDecoration(
          color: AppColors.adapt(Color(0xFFD9F5E2)),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.check_rounded,
          size: 30,
          color: AppColors.adapt(Color(0xFF2F6B4D)),
        ),
      )
          : CircularProgressIndicator(
        strokeWidth: 5,
        color: AppColors.adapt(Color(0xFF2F6B4D)),
        backgroundColor: AppColors.adapt(Color(0xFFD9F5E2)),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOut,
      builder: (context, value, _) {
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'PROGRESS',
                  style: GoogleFonts.dmSans(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                    color: AppColors.muted,
                  ),
                ),
                Text(
                  '${(value * 100).round()}%',
                  style: GoogleFonts.dmSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.adapt(const Color(0xFF2F6B4D)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Stack(
                children: [
                  Container(height: 7, color: AppColors.adapt(const Color(0xFFD9F5E2))),
                  FractionallySizedBox(
                    widthFactor: value.clamp(0.0, 1.0),
                    child: Container(height: 7, color: AppColors.forest),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

enum _StepStatus { done, running, queued }

class _StepRow extends StatelessWidget {
  const _StepRow({required this.name, required this.status});

  final String name;
  final _StepStatus status;

  @override
  Widget build(BuildContext context) {
    final dotColor = switch (status) {
      _StepStatus.done => AppColors.adapt(const Color(0xFF3F8F68)),
      _StepStatus.running => AppColors.adapt(const Color(0xFFB8801E)),
      _StepStatus.queued => AppColors.adapt(const Color(0xFFCAD3CE)),
    };
    final label = switch (status) {
      _StepStatus.done => 'DONE',
      _StepStatus.running => 'RUNNING',
      _StepStatus.queued => 'QUEUED',
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              name,
              style: GoogleFonts.dmSans(
                fontSize: 14,
                color: status == _StepStatus.queued
                    ? AppColors.muted
                    : AppColors.text,
              ),
            ),
          ),
          Text(
            label,
            style: GoogleFonts.dmSans(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}