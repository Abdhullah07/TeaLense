import 'package:flutter/material.dart';
import 'package:tealense/theme/app_colors.dart';
import 'package:tealense/services/auth_service.dart';

enum Grade { high, medium, low, reject }

extension GradeStyle on Grade {
  String get label => switch (this) {
    Grade.high => 'High',
    Grade.medium => 'Medium',
    Grade.low => 'Low',
    Grade.reject => 'Reject',
  };

  Color get background => switch (this) {
    Grade.high => AppColors.adapt(const Color(0xFFDDF7E6)),
    Grade.medium => AppColors.adapt(const Color(0xFFFFF1C2)),
    Grade.low => AppColors.adapt(const Color(0xFFFFDDB3)),
    Grade.reject => AppColors.adapt(const Color(0xFFFFDCDC)),
  };

  Color get foreground => switch (this) {
    Grade.high => AppColors.adapt(const Color(0xFF1F7A4D)),
    Grade.medium => AppColors.adapt(const Color(0xFF8A6A00)),
    Grade.low => AppColors.adapt(const Color(0xFFA05A00)),
    Grade.reject => AppColors.adapt(const Color(0xFFB03030)),
  };
}

class ScanBatch {
  const ScanBatch({
    required this.number,
    required this.supplier,
    required this.time,
    required this.grade,
    required this.confidence,
  });

  final int number;
  final String supplier;
  final String time;
  final Grade grade;
  final int confidence; // percent
}

class DashboardStats {
  const DashboardStats({
    required this.scansToday,
    required this.avgConfidence,
    required this.highGradePercent,
    required this.highCount,
    required this.mediumCount,
    required this.lowRejectCount,
  });

  final int scansToday;
  final int avgConfidence;
  final int highGradePercent;
  final int highCount;
  final int mediumCount;
  final int lowRejectCount;
}

/// Demo data matching the mockup.
/// TODO: replace with real data from your backend / local database.
class SampleData {
  SampleData._();

  /// From the signed-in account (see services/auth_service.dart).
  static String get userName => AuthService.instance.username;
  static String get factoryName => AuthService.instance.factoryName;

  static const stats = DashboardStats(
    scansToday: 24,
    avgConfidence: 91,
    highGradePercent: 63,
    highCount: 15,
    mediumCount: 7,
    lowRejectCount: 2,
  );

  static const recent = [
    ScanBatch(
      number: 65,
      supplier: 'Perera Estate',
      time: '09:42',
      grade: Grade.high,
      confidence: 91,
    ),
    ScanBatch(
      number: 64,
      supplier: 'Silva Gardens',
      time: '09:11',
      grade: Grade.high,
      confidence: 88,
    ),
    ScanBatch(
      number: 63,
      supplier: 'Jayawardena Estate',
      time: '08:37',
      grade: Grade.medium,
      confidence: 72,
    ),
    ScanBatch(
      number: 62,
      supplier: 'Bandara Gardens',
      time: '08:02',
      grade: Grade.reject,
      confidence: 31,
    ),
    ScanBatch(
      number: 61,
      supplier: 'Fernando Plots',
      time: '07:48',
      grade: Grade.low,
      confidence: 47,
    ),
  ];
}