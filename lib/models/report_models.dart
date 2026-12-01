import 'package:flutter/material.dart';
import 'package:tealense/models/dashboard_models.dart';
import 'package:tealense/models/history_models.dart';
import 'package:tealense/models/supplier_models.dart';

class GradeShare {
  const GradeShare({
    required this.label,
    required this.percent,
    required this.color,
  });

  final String label;
  final int percent;
  final Color color;
}

class SupplierScore {
  const SupplierScore({
    required this.name,
    required this.highPercent,
    required this.color,
  });

  final String name;
  final int highPercent;
  final Color color;
}

class InsightItem {
  const InsightItem({required this.text, required this.accent});

  final String text;
  final Color accent;
}

/// Everything the Reports screen shows for one time range.
class ReportView {
  const ReportView({
    required this.period,
    required this.gradeTitle,
    required this.totalBatches,
    required this.totalLabel,
    required this.gradeShares,
    required this.supplierTitle,
    required this.suppliers,
    required this.insights,
    this.isEmpty = false,
  });

  final String period; // shown in the header, e.g. "August 2026"
  final String gradeTitle;
  final int totalBatches;
  final String totalLabel; // word under the number in the donut
  final List<GradeShare> gradeShares;
  final String supplierTitle;
  final List<SupplierScore> suppliers;
  final List<InsightItem> insights;

  /// True when there are no saved batches for this view yet.
  final bool isEmpty;
}

/// Demo data matching the mockups.
/// TODO: replace with real analytics from your backend / local database.
class ReportData {
  ReportData._();

  static const _green = Color(0xFF2F6B4D);
  static const _amber = Color(0xFFB8801E);
  static const _orange = Color(0xFFE8590C);
  static const _red = Color(0xFF9B1C1C);
  static const _lightGreen = Color(0xFF3F8F68);

  static const _supplierBars = [
    SupplierScore(
      name: 'Perera Estate',
      highPercent: 89,
      color: Color(0xFF1B4430),
    ),
    SupplierScore(name: 'Silva Gardens', highPercent: 74, color: _green),
    SupplierScore(name: 'Jayawardena Estate', highPercent: 61, color: _amber),
    SupplierScore(name: 'Fernando Plots', highPercent: 48, color: _orange),
    SupplierScore(name: 'Bandara Gardens', highPercent: 38, color: _red),
  ];

  /// "This month" tab.
  static const month = ReportView(
    period: 'August 2026',
    gradeTitle: 'Grade distribution',
    totalBatches: 284,
    totalLabel: 'Batches',
    gradeShares: [
      GradeShare(label: 'High', percent: 63, color: _green),
      GradeShare(label: 'Medium', percent: 21, color: _amber),
      GradeShare(label: 'Low', percent: 13, color: _orange),
      GradeShare(label: 'Reject', percent: 3, color: _red),
    ],
    supplierTitle: 'Supplier performance',
    suppliers: _supplierBars,
    insights: [
      InsightItem(
        text: 'Perera Estate leads with 89% high-grade deliveries this month — '
            'prioritise their intake slots.',
        accent: Color(0xFF3F8F68),
      ),
      InsightItem(
        text: 'Bandara Gardens dropped to 38% high grade with a 21% reject '
            'rate. Field advisory recommended.',
        accent: _amber,
      ),
      InsightItem(
        text: 'Best performing intake window is Tuesday 07:00–09:00, '
            'averaging 78% high grade.',
        accent: Color(0xFF2F57D5),
      ),
    ],
  );

  /// "Last 3 months" tab.
  static const quarter = ReportView(
    period: 'Jun – Aug 2026',
    gradeTitle: 'Grade distribution · 3 months',
    totalBatches: 812,
    totalLabel: 'Batches',
    gradeShares: [
      GradeShare(label: 'High', percent: 58, color: _green),
      GradeShare(label: 'Medium', percent: 24, color: _amber),
      GradeShare(label: 'Low', percent: 14, color: _orange),
      GradeShare(label: 'Reject', percent: 4, color: _red),
    ],
    supplierTitle: 'Avg high-grade rate (3 months)',
    suppliers: _supplierBars,
    insights: [
      InsightItem(
        text: 'Quarter high-grade share is 58%, five points below the August '
            'figure — August was the strongest month.',
        accent: Color(0xFF3F8F68),
      ),
      InsightItem(
        text: 'Rejects held at 4% across 812 batches, driven mostly by '
            'Bandara Gardens and Fernando Plots.',
        accent: _amber,
      ),
      InsightItem(
        text: 'Perera Estate improved from 82% in March to 89% in August — '
            'the steadiest upward trend in the network.',
        accent: Color(0xFF2F57D5),
      ),
    ],
  );

  /// "By supplier" tab.
  static const bySupplier = ReportView(
    period: 'Ranked by intake volume',
    gradeTitle: 'Share of intake volume',
    totalBatches: 461,
    totalLabel: 'Deliveries',
    gradeShares: [
      GradeShare(label: 'Perera', percent: 31, color: Color(0xFF1B4430)),
      GradeShare(label: 'Silva', percent: 26, color: _green),
      GradeShare(label: 'Jayawardena', percent: 21, color: _lightGreen),
      GradeShare(label: 'Fernando', percent: 14, color: _amber),
      GradeShare(label: 'Bandara', percent: 9, color: _orange),
    ],
    supplierTitle: 'High-grade rate by supplier',
    suppliers: [
      SupplierScore(
        name: 'Perera Estate · 142 loads',
        highPercent: 89,
        color: Color(0xFF1B4430),
      ),
      SupplierScore(
        name: 'Silva Gardens · 118 loads',
        highPercent: 74,
        color: _green,
      ),
      SupplierScore(
        name: 'Jayawardena Estate · 96 loads',
        highPercent: 61,
        color: _amber,
      ),
      SupplierScore(
        name: 'Fernando Plots · 64 loads',
        highPercent: 48,
        color: _orange,
      ),
      SupplierScore(
        name: 'Bandara Gardens · 41 loads',
        highPercent: 38,
        color: _red,
      ),
    ],
    insights: [
      InsightItem(
        text: 'Perera Estate supplies 31% of all intake and grades highest at '
            '89% — the anchor supplier.',
        accent: _lightGreen,
      ),
      InsightItem(
        text: 'Fernando Plots and Bandara Gardens together account for 35% of '
            'all rejected batches.',
        accent: _amber,
      ),
      InsightItem(
        text: 'Silva Gardens has the best volume-to-quality balance: 118 '
            'loads at 74% high grade.',
        accent: Color(0xFF2F57D5),
      ),
    ],
  );

  // =========================================================================
  // Real numbers, worked out from the saved batches (see state/history_store).
  // The demo views above are no longer used by the Reports screen.
  // =========================================================================

  static const _fullMonths = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  static const _shortMonths = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// Chip index: 0 = This month, 1 = Last 3 months, 2 = By supplier.
  static ReportView fromHistory(
      int filter,
      List<HistoryEntry> all, {
        DateTime? now,
      }) {
    final today = now ?? DateTime.now();
    return switch (filter) {
      1 => _periodView(all, today, 3),
      2 => _supplierView(all),
      _ => _periodView(all, today, 1),
    };
  }

  static int _pct(int part, int whole) =>
      whole == 0 ? 0 : (part * 100 / whole).round();

  static DateTime _monthStart(DateTime today, int monthsBack) =>
      DateTime(today.year, today.month - monthsBack);

  static List<HistoryEntry> _inRange(
      List<HistoryEntry> all,
      DateTime start,
      DateTime endExclusive,
      ) {
    return all.where((e) {
      final d = parseEntryDate(e);
      return d != null && !d.isBefore(start) && d.isBefore(endExclusive);
    }).toList();
  }

  static Map<String, List<HistoryEntry>> _group(List<HistoryEntry> list) {
    final map = <String, List<HistoryEntry>>{};
    for (final e in list) {
      map.putIfAbsent(e.supplier.trim().toLowerCase(), () => []).add(e);
    }
    return map;
  }

  static Color _barColor(int highPercent) {
    if (highPercent >= 80) return const Color(0xFF1B4430);
    if (highPercent >= 65) return _green;
    if (highPercent >= 50) return _amber;
    if (highPercent >= 40) return _orange;
    return _red;
  }

  static List<GradeShare> _gradeShares(List<HistoryEntry> list) {
    int count(Grade g) => list.where((e) => e.grade == g).length;
    return [
      GradeShare(label: 'High', percent: _pct(count(Grade.high), list.length), color: _green),
      GradeShare(label: 'Medium', percent: _pct(count(Grade.medium), list.length), color: _amber),
      GradeShare(label: 'Low', percent: _pct(count(Grade.low), list.length), color: _orange),
      GradeShare(label: 'Reject', percent: _pct(count(Grade.reject), list.length), color: _red),
    ];
  }

  /// One bar per supplier: the share of their batches graded High.
  static List<SupplierScore> _supplierScores(
      Map<String, List<HistoryEntry>> groups, {
        bool showLoads = false,
        bool sortByVolume = false,
      }) {
    final rows = [
      for (final items in groups.values)
        (
        name: items.first.supplier,
        count: items.length,
        high: _pct(items.where((e) => e.grade == Grade.high).length, items.length),
        ),
    ];
    rows.sort((a, b) {
      if (sortByVolume) {
        final byCount = b.count.compareTo(a.count);
        if (byCount != 0) return byCount;
      }
      final byHigh = b.high.compareTo(a.high);
      return byHigh != 0 ? byHigh : b.count.compareTo(a.count);
    });
    return [
      for (final r in rows.take(8))
        SupplierScore(
          name: showLoads
              ? '${r.name} · ${r.count} ${r.count == 1 ? 'load' : 'loads'}'
              : r.name,
          highPercent: r.high,
          color: _barColor(r.high),
        ),
    ];
  }

  // --------------------------------------------------- This month / 3 months

  static ReportView _periodView(List<HistoryEntry> all, DateTime today, int months) {
    final start = _monthStart(today, months - 1);
    final end = DateTime(today.year, today.month + 1); // start of next month
    final list = _inRange(all, start, end);

    final String period;
    final String phrase;
    if (months == 1) {
      period = '${_fullMonths[today.month - 1]} ${today.year}';
      phrase = 'this month';
    } else {
      final from = _shortMonths[start.month - 1];
      final to = _shortMonths[today.month - 1];
      period = start.year == today.year
          ? '$from – $to ${today.year}'
          : '$from ${start.year} – $to ${today.year}';
      phrase = 'in the last $months months';
    }
    final gradeTitle =
    months == 1 ? 'Grade distribution' : 'Grade distribution · $months months';
    final supplierTitle =
    months == 1 ? 'Supplier performance' : 'Avg high-grade rate ($months months)';

    if (list.isEmpty) {
      return ReportView(
        period: period,
        gradeTitle: gradeTitle,
        totalBatches: 0,
        totalLabel: 'Batches',
        gradeShares: const [],
        supplierTitle: supplierTitle,
        suppliers: const [],
        insights: const [],
        isEmpty: true,
      );
    }

    final groups = _group(list);
    return ReportView(
      period: period,
      gradeTitle: gradeTitle,
      totalBatches: list.length,
      totalLabel: 'Batches',
      gradeShares: _gradeShares(list),
      supplierTitle: supplierTitle,
      suppliers: _supplierScores(groups),
      insights: _periodInsights(all, list, groups, today, months, phrase),
    );
  }

  static List<InsightItem> _periodInsights(
      List<HistoryEntry> all,
      List<HistoryEntry> list,
      Map<String, List<HistoryEntry>> groups,
      DateTime today,
      int months,
      String phrase,
      ) {
    final insights = <InsightItem>[];
    String batches(int n) => n == 1 ? 'batch' : 'batches';

    // 1. The supplier with the highest high-grade share.
    final bars = _supplierScores(groups);
    if (bars.isNotEmpty) {
      final top = bars.first;
      final n = groups.values
          .firstWhere((g) => g.first.supplier == top.name.split(' · ').first)
          .length;
      insights.add(InsightItem(
        text: '${top.name} has the highest high-grade share $phrase: '
            '${top.highPercent}% across $n ${batches(n)}.',
        accent: _lightGreen,
      ));
    }

    // 2. Rejects.
    final rejects = list.where((e) => e.grade == Grade.reject).toList();
    if (rejects.isEmpty) {
      insights.add(InsightItem(
        text: 'No batches were rejected $phrase.',
        accent: _lightGreen,
      ));
    } else {
      final bySupplier = _group(rejects).values.toList()
        ..sort((a, b) => b.length.compareTo(a.length));
      final main = bySupplier.first;
      final mostly = main.length * 2 >= rejects.length
          ? ', mostly from ${main.first.supplier}'
          : '';
      insights.add(InsightItem(
        text: '${_pct(rejects.length, list.length)}% of batches were rejected '
            '$phrase (${rejects.length} of ${list.length})$mostly.',
        accent: _amber,
      ));
    }

    // 3. How the high-grade share is moving.
    final highNow = _pct(list.where((e) => e.grade == Grade.high).length, list.length);
    if (months == 1) {
      final previous = _inRange(all, _monthStart(today, 1), _monthStart(today, 0));
      if (previous.isNotEmpty) {
        final highBefore = _pct(
          previous.where((e) => e.grade == Grade.high).length,
          previous.length,
        );
        final diff = highNow - highBefore;
        final change = diff == 0
            ? 'unchanged from'
            : '${diff.abs()} ${diff.abs() == 1 ? 'point' : 'points'} '
            '${diff > 0 ? 'up from' : 'down from'}';
        insights.add(InsightItem(
          text: 'High-grade share is $highNow%, $change last month ($highBefore%).',
          accent: const Color(0xFF2F57D5),
        ));
      }
    } else {
      // Strongest month in the period.
      final monthRows = <(DateTime, int)>[];
      for (var back = months - 1; back >= 0; back--) {
        final m = _monthStart(today, back);
        final inMonth = _inRange(all, m, DateTime(m.year, m.month + 1));
        if (inMonth.isNotEmpty) {
          monthRows.add((
          m,
          _pct(inMonth.where((e) => e.grade == Grade.high).length, inMonth.length),
          ));
        }
      }
      if (monthRows.length >= 2) {
        monthRows.sort((a, b) => b.$2.compareTo(a.$2));
        final best = monthRows.first;
        insights.add(InsightItem(
          text: '${_fullMonths[best.$1.month - 1]} was the strongest month, '
              'with ${best.$2}% graded High.',
          accent: const Color(0xFF2F57D5),
        ));
      }
    }

    // 4. Scans the model was unsure about.
    final unsure = list.where((e) => e.confidence < 70).length;
    if (unsure > 0) {
      insights.add(InsightItem(
        text: '$unsure of ${list.length} ${list.length == 1 ? 'scan' : 'scans'} '
            'had model confidence below 70%. Retaking those photos gives a '
            'surer grade.',
        accent: _amber,
      ));
    } else if (insights.length < 3) {
      final avg = (list.fold<int>(0, (sum, e) => sum + e.confidence) / list.length).round();
      insights.add(InsightItem(
        text: 'Average model confidence is $avg% across ${list.length} '
            '${list.length == 1 ? 'scan' : 'scans'}.',
        accent: const Color(0xFF2F57D5),
      ));
    }
    return insights;
  }

  // ---------------------------------------------------------------- By supplier

  static ReportView _supplierView(List<HistoryEntry> all) {
    if (all.isEmpty) {
      return const ReportView(
        period: 'Ranked by intake volume',
        gradeTitle: 'Share of intake volume',
        totalBatches: 0,
        totalLabel: 'Deliveries',
        gradeShares: [],
        supplierTitle: 'High-grade rate by supplier',
        suppliers: [],
        insights: [],
        isEmpty: true,
      );
    }

    final groups = _group(all);
    final ordered = groups.values.toList()
      ..sort((a, b) => b.length.compareTo(a.length));

    // Short names for the donut legend (first word), unless two would clash.
    final firstWords = [for (final g in ordered) g.first.supplier.trim().split(' ').first];
    String shortName(int i) => firstWords.where((w) => w == firstWords[i]).length > 1
        ? ordered[i].first.supplier
        : firstWords[i];

    const palette = [
      Color(0xFF1B4430),
      _green,
      _lightGreen,
      _amber,
      _orange,
    ];
    final shares = <GradeShare>[];
    for (var i = 0; i < ordered.length && i < 5; i++) {
      shares.add(GradeShare(
        label: shortName(i),
        percent: _pct(ordered[i].length, all.length),
        color: palette[i],
      ));
    }
    if (ordered.length > 5) {
      final rest = ordered.skip(5).fold<int>(0, (sum, g) => sum + g.length);
      shares.add(GradeShare(
        label: 'Others',
        percent: _pct(rest, all.length),
        color: const Color(0xFF9AA6A0),
      ));
    }

    // Insights
    final insights = <InsightItem>[];
    final topGroup = ordered.first;
    final topHigh = _pct(topGroup.where((e) => e.grade == Grade.high).length, topGroup.length);
    if (ordered.length == 1) {
      insights.add(InsightItem(
        text: '${topGroup.first.supplier} is your only supplier so far: '
            '${topGroup.length} ${topGroup.length == 1 ? 'load' : 'loads'}, '
            '$topHigh% high grade.',
        accent: _lightGreen,
      ));
    } else {
      insights.add(InsightItem(
        text: '${topGroup.first.supplier} supplies '
            '${_pct(topGroup.length, all.length)}% of all intake and grades '
            '$topHigh% high.',
        accent: _lightGreen,
      ));
      final byQuality = [...ordered]..sort((a, b) {
        final ha = _pct(a.where((e) => e.grade == Grade.high).length, a.length);
        final hb = _pct(b.where((e) => e.grade == Grade.high).length, b.length);
        return ha.compareTo(hb);
      });
      final low = byQuality.first;
      insights.add(InsightItem(
        text: '${low.first.supplier} has the lowest high-grade rate at '
            '${_pct(low.where((e) => e.grade == Grade.high).length, low.length)}% '
            'across ${low.length} ${low.length == 1 ? 'load' : 'loads'}.',
        accent: _amber,
      ));
    }
    final rejects = all.where((e) => e.grade == Grade.reject).toList();
    if (rejects.isEmpty) {
      insights.add(const InsightItem(
        text: 'No batches have been rejected so far.',
        accent: _lightGreen,
      ));
    } else {
      final byRejects = _group(rejects).values.toList()
        ..sort((a, b) => b.length.compareTo(a.length));
      final main = byRejects.first;
      insights.add(InsightItem(
        text: '${main.first.supplier} accounts for '
            '${_pct(main.length, rejects.length)}% of all rejected batches '
            '(${main.length} of ${rejects.length}).',
        accent: const Color(0xFF2F57D5),
      ));
    }

    return ReportView(
      period: 'Ranked by intake volume',
      gradeTitle: 'Share of intake volume',
      totalBatches: all.length,
      totalLabel: 'Deliveries',
      gradeShares: shares,
      supplierTitle: 'High-grade rate by supplier',
      suppliers: _supplierScores(groups, showLoads: true, sortByVolume: true),
      insights: insights,
    );
  }

  /// Maps the chip index (0 = This month, 1 = Last 3 months,
  /// 2 = By supplier) to the data to show.
  static ReportView forFilter(int index) => switch (index) {
    1 => quarter,
    2 => bySupplier,
    _ => month,
  };
}