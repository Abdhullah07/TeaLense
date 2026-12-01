import 'package:flutter/material.dart';
import 'package:tealense/state/scan_session.dart';
import 'package:tealense/theme/app_colors.dart';

enum QualityLevel { good, minor, poor }

extension QualityLevelStyle on QualityLevel {
  Color get color => switch (this) {
    QualityLevel.good => AppColors.adapt(const Color(0xFF2F6B4D)),
    QualityLevel.minor => AppColors.adapt(const Color(0xFFB8801E)),
    QualityLevel.poor => AppColors.adapt(const Color(0xFFB03030)),
  };
}

class QualityCheck {
  const QualityCheck(this.label, this.value, this.level);

  final String label;
  final String value; // text shown on the right, e.g. "Good"
  final QualityLevel level;
}

/// Default values for the Preview & Confirm screen.
/// TODO: replace with the real batch details and the image quality
/// results returned by your AI model.
class ScanDefaults {
  ScanDefaults._();

  /// From the Batch Details screen (demo values if nothing was entered).
  static int get batchNumber => ScanSession.instance.batchNumber ?? 65;
  static String get supplier =>
      ScanSession.instance.supplier ?? 'Perera Estate';
  static int get weightKg => ScanSession.instance.weightKg ?? 42;
  static String get location => ScanSession.instance.location ?? 'Kandy';

  static const qualityChecks = [
    QualityCheck('Brightness', 'Good', QualityLevel.good),
    QualityCheck('Focus', 'Good', QualityLevel.good),
    QualityCheck('Leaf coverage', 'Good', QualityLevel.good),
    QualityCheck('Overlap detected', 'Minor', QualityLevel.minor),
  ];

  static String get batchLabel =>
      'Batch #${batchNumber.toString().padLeft(3, '0')}';

  /// e.g. "10 Aug 2026"
  static String dateLabel([DateTime? date]) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final d = date ?? DateTime.now();
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }
}