import 'package:flutter/material.dart';
import 'package:tealense/models/dashboard_models.dart';
import 'package:tealense/models/history_models.dart';
import 'package:tealense/theme/app_colors.dart';

enum SupplierRating { top, good, fair, low, poor, unrated }

extension SupplierRatingStyle on SupplierRating {
  String get label => switch (this) {
    SupplierRating.top => 'Top',
    SupplierRating.good => 'Good',
    SupplierRating.fair => 'Fair',
    SupplierRating.low => 'Low',
    SupplierRating.poor => 'Poor',
    SupplierRating.unrated => 'New',
  };

  /// Chip background.
  Color get background => switch (this) {
    SupplierRating.top => AppColors.adapt(const Color(0xFFD9F5E2)),
    SupplierRating.good => AppColors.adapt(const Color(0xFFDDF8E8)),
    SupplierRating.fair => AppColors.adapt(const Color(0xFFFFF1C2)),
    SupplierRating.low => AppColors.adapt(const Color(0xFFFFDDB3)),
    SupplierRating.poor => AppColors.adapt(const Color(0xFFFFDCDC)),
    SupplierRating.unrated => AppColors.fieldFill,
  };

  /// Chip text colour.
  Color get foreground => switch (this) {
    SupplierRating.top => AppColors.adapt(const Color(0xFF14532D)),
    SupplierRating.good => AppColors.adapt(const Color(0xFF1F7A4D)),
    SupplierRating.fair => AppColors.adapt(const Color(0xFF8A6A00)),
    SupplierRating.low => AppColors.adapt(const Color(0xFFA05A00)),
    SupplierRating.poor => AppColors.adapt(const Color(0xFFB03030)),
    SupplierRating.unrated => AppColors.label,
  };

  /// Background of the expanded detail panel.
  Color get panelBackground => switch (this) {
    SupplierRating.top => AppColors.adapt(const Color(0xFFEBFCF0)),
    SupplierRating.good => AppColors.adapt(const Color(0xFFEFFCF3)),
    SupplierRating.fair => AppColors.adapt(const Color(0xFFFFF8E1)),
    SupplierRating.low => AppColors.adapt(const Color(0xFFFFF1E4)),
    SupplierRating.poor => AppColors.adapt(const Color(0xFFFFEDED)),
    SupplierRating.unrated => AppColors.fieldFill,
  };

  /// Fill colour of the trend bars.
  Color get barColor => switch (this) {
    SupplierRating.top => AppColors.adapt(const Color(0xFF2F6B4D)),
    SupplierRating.good => AppColors.adapt(const Color(0xFF3F8F68)),
    SupplierRating.fair => AppColors.adapt(const Color(0xFFB8801E)),
    SupplierRating.low => AppColors.adapt(const Color(0xFFE8590C)),
    SupplierRating.poor => AppColors.adapt(const Color(0xFF9B1C1C)),
    SupplierRating.unrated => AppColors.iconGreen,
  };

  /// Track colour behind the trend bars.
  Color get barTrack => switch (this) {
    SupplierRating.top => AppColors.adapt(const Color(0xFFD3F0DD)),
    SupplierRating.good => AppColors.adapt(const Color(0xFFD3F0DD)),
    SupplierRating.fair => AppColors.adapt(const Color(0xFFF3E3B0)),
    SupplierRating.low => AppColors.adapt(const Color(0xFFF9D8BC)),
    SupplierRating.poor => AppColors.adapt(const Color(0xFFF3C9C9)),
    SupplierRating.unrated => AppColors.divider,
  };
}

/// A supplier the factory buys from. Added once, saved in the account.
class Supplier {
  const Supplier({
    required this.id,
    required this.name,
    required this.phone,
    required this.location,
  });

  final String id;
  final String name;
  final String phone;
  final String location;

  Supplier copyWith({String? phone, String? location}) => Supplier(
    id: id,
    name: name,
    phone: phone ?? this.phone,
    location: location ?? this.location,
  );

  /// "Perera Estate" -> "PE"
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts[1][0]).toUpperCase();
  }
}

const _monthNames = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// "27 Oct 2026" -> DateTime. Returns null if the text can't be read.
DateTime? parseEntryDate(HistoryEntry entry) {
  final parts = entry.date.trim().split(RegExp(r'\s+'));
  if (parts.length != 3) return null;
  final day = int.tryParse(parts[0]);
  final month = _monthNames.indexOf(parts[1]) + 1;
  final year = int.tryParse(parts[2]);
  if (day == null || month == 0 || year == null) return null;
  return DateTime(year, month, day);
}

/// Numbers worked out from the saved batches of one supplier.
class SupplierStats {
  const SupplierStats({
    required this.deliveries,
    required this.highPercent,
    required this.rejectPercent,
    required this.trend,
    required this.rating,
  });

  final int deliveries;
  final int highPercent;
  final int rejectPercent;

  /// High-grade percentage for each of the last six months, oldest first.
  /// Null for a month with no batches.
  final List<int?> trend;
  final SupplierRating rating;

  /// The last six months (oldest first), as the first day of each month.
  static List<DateTime> recentMonths([DateTime? now]) {
    final n = now ?? DateTime.now();
    return [for (var i = 5; i >= 0; i--) DateTime(n.year, n.month - i)];
  }

  static List<String> recentMonthLabels([DateTime? now]) =>
      [for (final m in recentMonths(now)) _monthNames[m.month - 1]];

  static SupplierRating ratingFor(int highPercent) {
    if (highPercent >= 80) return SupplierRating.top;
    if (highPercent >= 65) return SupplierRating.good;
    if (highPercent >= 50) return SupplierRating.fair;
    if (highPercent >= 40) return SupplierRating.low;
    return SupplierRating.poor;
  }

  /// Works out the numbers from the saved batches (matched by supplier name).
  static SupplierStats compute(
      String supplierName,
      List<HistoryEntry> entries, {
        DateTime? now,
      }) {
    final key = supplierName.trim().toLowerCase();
    final mine = entries
        .where((e) => e.supplier.trim().toLowerCase() == key)
        .toList();

    final trend = <int?>[];
    for (final month in recentMonths(now)) {
      final inMonth = mine.where((e) {
        final d = parseEntryDate(e);
        return d != null && d.year == month.year && d.month == month.month;
      }).toList();
      if (inMonth.isEmpty) {
        trend.add(null);
      } else {
        final high = inMonth.where((e) => e.grade == Grade.high).length;
        trend.add((high * 100 / inMonth.length).round());
      }
    }

    if (mine.isEmpty) {
      return SupplierStats(
        deliveries: 0,
        highPercent: 0,
        rejectPercent: 0,
        trend: trend,
        rating: SupplierRating.unrated,
      );
    }

    final high = mine.where((e) => e.grade == Grade.high).length;
    final reject = mine.where((e) => e.grade == Grade.reject).length;
    final highPercent = (high * 100 / mine.length).round();
    return SupplierStats(
      deliveries: mine.length,
      highPercent: highPercent,
      rejectPercent: (reject * 100 / mine.length).round(),
      trend: trend,
      rating: ratingFor(highPercent),
    );
  }
}