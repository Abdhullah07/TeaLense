import 'package:tealense/models/dashboard_models.dart';

/// One saved batch. Stored in Cloud Firestore under the signed-in account
/// (users/{uid}/batches/{id}). See state/history_store.dart.
class HistoryEntry {
  const HistoryEntry({
    this.id,
    required this.number,
    required this.supplier,
    required this.date,
    required this.time,
    required this.location,
    required this.weightKg,
    required this.grade,
    required this.confidence,
    this.decision,
    this.notes,
    this.probabilities,
    this.hasPhoto = false,
    this.savedAtMs,
    this.aiGrade,
    this.gradeSource = 'ai',
    this.correctedAtMs,
  });

  /// The Firestore document id (null until the batch is saved).
  final String? id;

  final int number;
  final String supplier;
  final String date; // e.g. "10 Aug 2026"
  final String time; // e.g. "09:42"
  final String location;
  final int weightKg;
  final Grade grade;
  final int confidence; // percent

  /// Set when the result was saved from the Save & Decide screen.
  final String? decision;
  final String? notes;

  /// The model's probability for each class, in the model's order:
  /// High, Low, Medium, Reject. Null for entries saved without them.
  final List<double>? probabilities;

  /// True when the leaf photo was saved with this batch.
  final bool hasPhoto;

  /// When it was saved (milliseconds since 1970). Used to sort the list.
  final int? savedAtMs;

  /// What the AI model predicted. [grade] is the FINAL grade: the same as
  /// this, unless a grader corrected it. Null on batches saved before
  /// corrections existed (then the AI grade is simply [grade]).
  final Grade? aiGrade;

  /// 'ai' = not reviewed, 'confirmed' = the grader agreed with the AI,
  /// 'corrected' = the grader changed the grade.
  final String gradeSource;

  /// When the grader reviewed it (milliseconds since 1970).
  final int? correctedAtMs;

  /// The grade the AI model gave.
  Grade get predictedGrade => aiGrade ?? grade;

  bool get isCorrected => gradeSource == 'corrected';

  /// True when a grader confirmed or corrected the grade.
  bool get isReviewed => gradeSource == 'confirmed' || gradeSource == 'corrected';

  HistoryEntry copyWith({
    String? id,
    int? weightKg,
    bool? hasPhoto,
    int? savedAtMs,
    Grade? grade,
    Grade? aiGrade,
    String? gradeSource,
    int? correctedAtMs,
  }) =>
      HistoryEntry(
        id: id ?? this.id,
        number: number,
        supplier: supplier,
        date: date,
        time: time,
        location: location,
        weightKg: weightKg ?? this.weightKg,
        grade: grade ?? this.grade,
        confidence: confidence,
        decision: decision,
        notes: notes,
        probabilities: probabilities,
        hasPhoto: hasPhoto ?? this.hasPhoto,
        savedAtMs: savedAtMs ?? this.savedAtMs,
        aiGrade: aiGrade ?? this.aiGrade,
        gradeSource: gradeSource ?? this.gradeSource,
        correctedAtMs: correctedAtMs ?? this.correctedAtMs,
      );

  String get batchLabel => 'Batch #${number.toString().padLeft(3, '0')}';

  /// The fields saved in Firestore.
  Map<String, dynamic> toMap() => {
    'number': number,
    'supplier': supplier,
    'date': date,
    'time': time,
    'location': location,
    'weightKg': weightKg,
    'grade': grade.name,
    'confidence': confidence,
    'decision': decision,
    'notes': notes,
    'probabilities': probabilities,
    'hasPhoto': hasPhoto,
    'savedAtMs': savedAtMs,
    'aiGrade': aiGrade?.name,
    'gradeSource': gradeSource,
    'correctedAtMs': correctedAtMs,
  };

  /// Reads a Firestore document. Returns null if it is missing key fields.
  static HistoryEntry? fromMap(String id, Map<String, dynamic> data) {
    final number = (data['number'] as num?)?.toInt();
    final supplier = data['supplier'] as String?;
    if (number == null || supplier == null) return null;

    final gradeName = data['grade'] as String?;
    final grade = Grade.values.firstWhere(
          (g) => g.name == gradeName,
      orElse: () => Grade.high,
    );

    return HistoryEntry(
      id: id,
      number: number,
      supplier: supplier,
      date: (data['date'] as String?) ?? '',
      time: (data['time'] as String?) ?? '',
      location: (data['location'] as String?) ?? '',
      weightKg: (data['weightKg'] as num?)?.toInt() ?? 0,
      grade: grade,
      confidence: (data['confidence'] as num?)?.toInt() ?? 0,
      decision: data['decision'] as String?,
      notes: data['notes'] as String?,
      probabilities: (data['probabilities'] as List?)
          ?.map((e) => (e as num).toDouble())
          .toList(),
      hasPhoto: (data['hasPhoto'] as bool?) ?? false,
      savedAtMs: (data['savedAtMs'] as num?)?.toInt(),
      aiGrade: Grade.values
          .where((g) => g.name == data['aiGrade'])
          .cast<Grade?>()
          .firstOrNull,
      gradeSource: (data['gradeSource'] as String?) ?? 'ai',
      correctedAtMs: (data['correctedAtMs'] as num?)?.toInt(),
    );
  }
}

/// Demo data from the earlier in-memory version.
/// Kept for reference. It is no longer used: history is now saved per account
/// in Cloud Firestore (see state/history_store.dart), so every account starts
/// with an empty list. You can delete this class when you no longer need it.
class HistoryData {
  HistoryData._();

  static const totalScans = 284;

  static const entries = [
    // 10 Aug 2026
    HistoryEntry(
      number: 65,
      supplier: 'Perera Estate',
      date: '10 Aug 2026',
      time: '09:42',
      location: 'Kandy',
      weightKg: 42,
      grade: Grade.high,
      confidence: 91,
    ),
    HistoryEntry(
      number: 64,
      supplier: 'Silva Gardens',
      date: '10 Aug 2026',
      time: '09:11',
      location: 'Nuwara Eliya',
      weightKg: 38,
      grade: Grade.high,
      confidence: 88,
    ),
    HistoryEntry(
      number: 63,
      supplier: 'Jayawardena Estate',
      date: '10 Aug 2026',
      time: '08:37',
      location: 'Uva',
      weightKg: 51,
      grade: Grade.medium,
      confidence: 72,
    ),
    HistoryEntry(
      number: 62,
      supplier: 'Bandara Gardens',
      date: '10 Aug 2026',
      time: '08:02',
      location: 'Matale',
      weightKg: 29,
      grade: Grade.reject,
      confidence: 31,
    ),
    HistoryEntry(
      number: 61,
      supplier: 'Fernando Plots',
      date: '10 Aug 2026',
      time: '07:48',
      location: 'Kandy',
      weightKg: 34,
      grade: Grade.low,
      confidence: 47,
    ),
    // 9 Aug 2026
    HistoryEntry(
      number: 65,
      supplier: 'Perera Estate',
      date: '9 Aug 2026',
      time: '09:42',
      location: 'Kandy',
      weightKg: 42,
      grade: Grade.high,
      confidence: 91,
    ),
    HistoryEntry(
      number: 64,
      supplier: 'Silva Gardens',
      date: '9 Aug 2026',
      time: '09:11',
      location: 'Nuwara Eliya',
      weightKg: 38,
      grade: Grade.high,
      confidence: 88,
    ),
    HistoryEntry(
      number: 63,
      supplier: 'Jayawardena Estate',
      date: '9 Aug 2026',
      time: '08:37',
      location: 'Uva',
      weightKg: 51,
      grade: Grade.medium,
      confidence: 72,
    ),
    HistoryEntry(
      number: 62,
      supplier: 'Bandara Gardens',
      date: '9 Aug 2026',
      time: '08:02',
      location: 'Matale',
      weightKg: 29,
      grade: Grade.reject,
      confidence: 31,
    ),
    HistoryEntry(
      number: 61,
      supplier: 'Fernando Plots',
      date: '9 Aug 2026',
      time: '07:48',
      location: 'Kandy',
      weightKg: 34,
      grade: Grade.low,
      confidence: 47,
    ),
  ];
}