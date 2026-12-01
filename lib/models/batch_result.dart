import 'package:flutter/material.dart';
import 'package:tealense/models/dashboard_models.dart';
import 'package:tealense/models/history_models.dart';
import 'package:tealense/services/grade_classifier.dart';
import 'package:tealense/state/history_store.dart';
import 'package:tealense/theme/app_colors.dart';

enum NoteKind { good, warning, critical }

extension NoteKindStyle on NoteKind {
  Color get color => switch (this) {
    NoteKind.good => AppColors.adapt(const Color(0xFF3F8F68)),
    NoteKind.warning => AppColors.adapt(const Color(0xFFB8801E)),
    NoteKind.critical => AppColors.adapt(const Color(0xFFB03030)),
  };
}

extension GradeResultStyle on Grade {
  /// Label shown in the pill under the confidence ring.
  String get resultLabel => switch (this) {
    Grade.high => 'High Grade',
    Grade.medium => 'Medium Grade',
    Grade.low => 'Low Grade',
    Grade.reject => 'Rejected',
  };

  /// Colour of the probability bars.
  Color get accent => switch (this) {
    Grade.high => AppColors.adapt(const Color(0xFF2F6B4D)),
    Grade.medium => AppColors.adapt(const Color(0xFFB8801E)),
    Grade.low => AppColors.adapt(const Color(0xFFE8590C)),
    Grade.reject => AppColors.adapt(const Color(0xFF9B1C1C)),
  };

  /// Colour of the ring on the dark header.
  Color get ringColor => switch (this) {
    Grade.high => const Color(0xFFDDF7E6),
    Grade.medium => const Color(0xFFFFE08A),
    Grade.low => const Color(0xFFFFB36B),
    Grade.reject => const Color(0xFFFF8F8F),
  };
}

class ResultNote {
  const ResultNote(this.text, this.kind);

  final String text;
  final NoteKind kind;
}

/// One probability row shown on the result screen.
class ProbabilityRow {
  const ProbabilityRow(this.grade, this.probability);

  final Grade grade;
  final double probability; // 0.0 - 1.0
}

class BatchResult {
  const BatchResult({
    required this.number,
    required this.supplier,
    required this.location,
    required this.weightKg,
    required this.grade,
    required this.aiGrade,
    required this.gradeSource,
    required this.confidence,
    required this.probabilities,
    required this.modelName,
    required this.notes,
    required this.criteria,
    required this.routeTitle,
    required this.routeDescription,
    required this.routeIcon,
    this.entry,
    this.photoPath,
  });

  final int number;
  final String supplier;
  final String location;
  final int weightKg;
  /// The FINAL grade (what the AI said, unless a grader corrected it).
  final Grade grade;

  /// What the AI model predicted.
  final Grade aiGrade;

  /// 'ai' (not reviewed), 'confirmed' or 'corrected' by a grader.
  final String gradeSource;

  bool get isCorrected => gradeSource == 'corrected';

  /// The model's confidence in the predicted grade, 0 - 100.
  final int confidence;

  /// The model's probability for each class, in the model's order:
  /// High, Low, Medium, Reject. Null for older demo entries.
  final List<double>? probabilities;

  final String modelName;
  final List<ResultNote> notes;

  /// What leaf of this grade typically looks like. A fixed guide for each
  /// grade, not something the model detected in this particular photo.
  final List<ResultNote> criteria;

  final String routeTitle;
  final String routeDescription;
  final IconData routeIcon;

  /// The saved history entry this result belongs to (null for a result that
  /// has not been saved yet). Used for editing and deleting.
  final HistoryEntry? entry;

  /// The photo that was analyzed (only while it is still on the phone).
  final String? photoPath;

  String get batchLabel => 'Batch #${number.toString().padLeft(3, '0')}';
  String get subtitle => '$supplier · $location · $weightKg kg';

  /// Probabilities in display order: High, Medium, Low, Reject.
  List<ProbabilityRow>? get probabilityRows {
    final p = probabilities;
    if (p == null || p.length != 4) return null;
    return [
      for (final g in const [Grade.high, Grade.medium, Grade.low, Grade.reject])
        ProbabilityRow(g, p[GradeClassifier.grades.indexOf(g)]),
    ];
  }

  /// A result straight from the AI model.
  factory BatchResult.fromPrediction({
    required int number,
    required String supplier,
    required String location,
    required int weightKg,
    required GradePrediction prediction,
    String? photoPath,
  }) =>
      BatchResult._build(
        number: number,
        supplier: supplier,
        location: location,
        weightKg: weightKg,
        grade: prediction.grade,
        aiGrade: prediction.grade,
        gradeSource: 'ai',
        confidence: prediction.confidencePercent,
        probabilities: prediction.probabilities,
        photoPath: photoPath,
      );

  factory BatchResult.fromHistory(HistoryEntry e) => BatchResult._build(
    number: e.number,
    supplier: e.supplier,
    location: e.location,
    weightKg: e.weightKg,
    grade: e.grade,
    aiGrade: e.predictedGrade,
    gradeSource: e.gradeSource,
    confidence: e.confidence,
    probabilities: e.probabilities,
  ).copyWith(entry: e);

  factory BatchResult.fromBatch(ScanBatch b) {
    final match = HistoryStore.instance.find(
      number: b.number,
      supplier: b.supplier,
      time: b.time,
    );
    if (match != null) return BatchResult.fromHistory(match);
    return BatchResult._build(
      number: b.number,
      supplier: b.supplier,
      location: '—',
      weightKg: 0,
      grade: b.grade,
      aiGrade: b.grade,
      gradeSource: 'ai',
      confidence: b.confidence,
      probabilities: null,
    );
  }

  BatchResult copyWith({int? weightKg, HistoryEntry? entry}) => BatchResult(
    number: number,
    supplier: supplier,
    location: location,
    weightKg: weightKg ?? this.weightKg,
    grade: grade,
    aiGrade: aiGrade,
    gradeSource: gradeSource,
    confidence: confidence,
    probabilities: probabilities,
    modelName: modelName,
    notes: notes,
    criteria: criteria,
    routeTitle: routeTitle,
    routeDescription: routeDescription,
    routeIcon: routeIcon,
    entry: entry ?? this.entry,
    photoPath: photoPath,
  );

  factory BatchResult._build({
    required int number,
    required String supplier,
    required String location,
    required int weightKg,
    required Grade grade,
    required Grade aiGrade,
    required String gradeSource,
    required int confidence,
    required List<double>? probabilities,
    String? photoPath,
  }) {
    final route = _route(grade);

    // What the model said, plus what the grader decided (if anything).
    final notes = _notes(aiGrade, confidence, probabilities);
    if (gradeSource == 'corrected') {
      notes.insert(
        0,
        ResultNote(
          'Corrected by the grader from ${aiGrade.label} to ${grade.label}.',
          NoteKind.warning,
        ),
      );
    } else if (gradeSource == 'confirmed') {
      notes.insert(
        0,
        const ResultNote('Confirmed by the grader.', NoteKind.good),
      );
    }
    return BatchResult(
      number: number,
      supplier: supplier,
      location: location,
      weightKg: weightKg,
      grade: grade,
      aiGrade: aiGrade,
      gradeSource: gradeSource,
      confidence: confidence,
      probabilities: probabilities,
      modelName: 'MobileNetV2 · on-device',
      notes: notes,
      criteria: _criteria(grade),
      routeTitle: route.$1,
      routeDescription: route.$2,
      routeIcon: route.$3,
      photoPath: photoPath,
    );
  }

  /// Suggested handling for each grade. These are the app's own rules,
  /// not something the model outputs.
  static (String, String, IconData) _route(Grade grade) => switch (grade) {
    Grade.high => (
    'Suggested route — Premium orthodox line',
    'Predicted High grade. Suitable for premium processing.',
    Icons.check_rounded,
    ),
    Grade.medium => (
    'Suggested route — Standard CTC line',
    'Predicted Medium grade. Suitable for standard processing.',
    Icons.swap_horiz_rounded,
    ),
    Grade.low => (
    'Suggested route — Secondary blend',
    'Predicted Low grade. Consider blending with higher-grade lots.',
    Icons.warning_amber_rounded,
    ),
    Grade.reject => (
    'Suggested route — Return to supplier',
    'Predicted Reject. Hold the lot for supplier review.',
    Icons.close_rounded,
    ),
  };

  /// Reference guide: what each grade usually looks like.
  static List<ResultNote> _criteria(Grade grade) => switch (grade) {
    Grade.high => const [
      ResultNote(
        'Uniform two-leaf-and-bud shape across the sample.',
        NoteKind.good,
      ),
      ResultNote(
        'Vibrant fresh green colour, no yellowing or oxidation edges.',
        NoteKind.good,
      ),
      ResultNote(
        'Minor leaf size variation is acceptable.',
        NoteKind.warning,
      ),
    ],
    Grade.medium => const [
      ResultNote(
        'Mostly uniform leaf shape, with some mature leaves present.',
        NoteKind.good,
      ),
      ResultNote(
        'Colour slightly dull or uneven in parts of the sample.',
        NoteKind.warning,
      ),
      ResultNote(
        'Moderate size variation; sorting before withering helps.',
        NoteKind.warning,
      ),
    ],
    Grade.low => const [
      ResultNote(
        'Coarse, mature leaves make up most of the sample.',
        NoteKind.warning,
      ),
      ResultNote(
        'Noticeable yellowing and uneven colour across the lot.',
        NoteKind.warning,
      ),
      ResultNote(
        'High size variation; blending with better lots is advised.',
        NoteKind.critical,
      ),
    ],
    Grade.reject => const [
      ResultNote(
        'Heavy damage or oxidation across the sample.',
        NoteKind.critical,
      ),
      ResultNote(
        'Stalks or foreign matter above the intake limit.',
        NoteKind.critical,
      ),
      ResultNote(
        'Not suitable for processing; return it to the supplier.',
        NoteKind.critical,
      ),
    ],
  };

  /// Plain statements worked out from the model's numbers only.
  static List<ResultNote> _notes(
      Grade grade,
      int confidence,
      List<double>? probabilities,
      ) {
    final kind = switch (grade) {
      Grade.high => NoteKind.good,
      Grade.medium || Grade.low => NoteKind.warning,
      Grade.reject => NoteKind.critical,
    };
    final notes = <ResultNote>[
      ResultNote('Predicted ${grade.label} with $confidence% confidence.', kind),
    ];

    if (probabilities != null && probabilities.length == 4) {
      // Second most likely class.
      final order = List<int>.generate(4, (i) => i)
        ..sort((a, b) => probabilities[b].compareTo(probabilities[a]));
      final second = order[1];
      final secondGrade = GradeClassifier.grades[second];
      final secondPercent = (probabilities[second] * 100).round();
      if (secondPercent >= 15) {
        notes.add(ResultNote(
          'Close call: ${secondGrade.label} also scored $secondPercent%. '
              'Check the sample by eye.',
          NoteKind.warning,
        ));
      } else {
        notes.add(ResultNote(
          'Next most likely grade: ${secondGrade.label} ($secondPercent%).',
          NoteKind.good,
        ));
      }
    }

    if (confidence < 70) {
      notes.add(const ResultNote(
        'Low confidence. Retake the photo on a flat, clean surface with even '
            'light before relying on this grade.',
        NoteKind.critical,
      ));
    }
    return notes;
  }
}