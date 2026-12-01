import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tealense/models/report_models.dart';
import 'package:tealense/services/report_pdf.dart';
import 'package:tealense/state/history_store.dart';
import 'package:tealense/theme/app_colors.dart';
import 'package:tealense/widgets/app_top_bar.dart';
import 'package:tealense/models/dashboard_models.dart';

class ReportsTab extends StatefulWidget {
  const ReportsTab({super.key});

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  static const _filters = ['This month', 'Last 3 months', 'By supplier'];
  int _filter = 0;

  /// True while a PDF is being made (for Share or Download).
  bool _sharing = false;

  /// The report on screen, or null (with a message) if there is nothing yet.
  ReportView? _viewToExport() {
    final view = ReportData.fromHistory(_filter, HistoryStore.instance.entries);
    if (view.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('There is nothing to export yet. Save a batch first.'),
        ),
      );
      return null;
    }
    return view;
  }

  /// Makes a PDF of the report on screen and opens the phone's share sheet.
  Future<void> _share() async {
    if (_sharing) return;
    final view = _viewToExport();
    if (view == null) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sharing = true);
    try {
      await ReportPdf.share(
        view: view,
        filterLabel: _filters[_filter],
        factoryName: SampleData.factoryName,
      );
    } catch (e) {
      debugPrint('Sharing the report failed: $e');
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not create the PDF. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  /// Makes a PDF of the report on screen and saves it where the user chooses.
  Future<void> _download() async {
    if (_sharing) return;
    final view = _viewToExport();
    if (view == null) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sharing = true);
    try {
      final saved = await ReportPdf.download(
        view: view,
        filterLabel: _filters[_filter],
        factoryName: SampleData.factoryName,
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            saved ? 'PDF saved to your phone.' : 'Download cancelled.',
          ),
        ),
      );
    } catch (e) {
      debugPrint('Saving the report failed: $e');
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not save the PDF. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds when batches are saved, edited or deleted.
    return ListenableBuilder(
      listenable: HistoryStore.instance,
      builder: (context, _) => _buildBody(
        context,
        ReportData.fromHistory(_filter, HistoryStore.instance.entries),
      ),
    );
  }

  Widget _buildBody(BuildContext context, ReportView view) {
    return ColoredBox(
      color: AppColors.dashboardBg,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Header(period: view.period),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (var i = 0; i < _filters.length; i++) ...[
                          _FilterChip(
                            label: _filters[i],
                            selected: _filter == i,
                            onTap: () => setState(() => _filter = i),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.topCenter,
                      children: [...previous, if (current != null) current],
                    ),
                    child: _ReportBody(
                      key: ValueKey('$_filter-${view.period}'),
                      view: view,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton.icon(
                      onPressed: _sharing ? null : _share,
                      icon: const Icon(Icons.share_outlined, size: 18),
                      label: Text(
                        _sharing ? 'Preparing PDF…' : 'Share this report',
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
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: OutlinedButton.icon(
                      onPressed: _sharing ? null : _download,
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: Text(
                        'Download PDF',
                        style: GoogleFonts.dmSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        foregroundColor: AppColors.accent,
                        side: BorderSide(color: AppColors.divider),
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
    );
  }
}

// ---------------------------------------------------------------------------
// Header, chips, labels
// ---------------------------------------------------------------------------

class _Header extends StatelessWidget {
  const _Header({required this.period});

  final String period;

  @override
  Widget build(BuildContext context) {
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppTopBar(),
          const SizedBox(height: 22),
          Text(
            'ANALYTICS',
            style: GoogleFonts.dmSans(
              color: AppColors.mint,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Insights',
            style: GoogleFonts.dmSerifDisplay(
              color: Colors.white,
              fontSize: 30,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${SampleData.factoryName} · $period',
            style: GoogleFonts.dmSans(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

/// Grade distribution, supplier bars and insights for one time range.
class _ReportBody extends StatelessWidget {
  const _ReportBody({super.key, required this.view});

  final ReportView view;

  @override
  Widget build(BuildContext context) {
    if (view.isEmpty) return const _EmptyReport();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(view.gradeTitle),
        const SizedBox(height: 12),
        _GradeDistributionCard(
          shares: view.gradeShares,
          totalBatches: view.totalBatches,
          totalLabel: view.totalLabel,
        ),
        const SizedBox(height: 24),
        _SectionLabel(view.supplierTitle),
        const SizedBox(height: 12),
        _SupplierPerformanceCard(suppliers: view.suppliers),
        const SizedBox(height: 24),
        const _SectionLabel('Insights'),
        const SizedBox(height: 12),
        for (final item in view.insights) ...[
          _InsightCard(item: item),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// Shown when there are no saved batches for the chosen period yet.
class _EmptyReport extends StatelessWidget {
  const _EmptyReport();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          Icon(Icons.bar_chart_rounded, size: 40, color: AppColors.muted),
          const SizedBox(height: 12),
          Text(
            'No batches in this period yet',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 20,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'The charts and insights fill in as you scan and save batches.',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(
              fontSize: 13,
              height: 1.4,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.forest : AppColors.fieldFill,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? Colors.white : AppColors.label,
          ),
        ),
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

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding = const EdgeInsets.all(20)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.divider),
      ),
      child: child,
    );
  }
}

// ---------------------------------------------------------------------------
// Grade distribution (donut chart)
// ---------------------------------------------------------------------------

class _GradeDistributionCard extends StatelessWidget {
  const _GradeDistributionCard({
    required this.shares,
    required this.totalBatches,
    required this.totalLabel,
  });

  final List<GradeShare> shares;
  final int totalBatches;
  final String totalLabel;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        children: [
          SizedBox(
            width: 200,
            height: 200,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size.square(200),
                  painter: _DonutPainter(shares: shares),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$totalBatches',
                      style: GoogleFonts.dmSerifDisplay(
                        fontSize: 32,
                        color: AppColors.text,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      totalLabel.toUpperCase(),
                      style: GoogleFonts.dmSans(
                        fontSize: 10,
                        letterSpacing: 1.2,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < shares.length; i += 2) ...[
            if (i > 0) const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _LegendItem(share: shares[i])),
                Expanded(
                  child: i + 1 < shares.length
                      ? _LegendItem(share: shares[i + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.share});

  final GradeShare share;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: AppColors.adapt(share.color), shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          '${share.label} · ${share.percent}%',
          style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.text),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.shares});

  final List<GradeShare> shares;

  static const _strokeWidth = 30.0;
  static const _gap = 0.025; // radians between segments

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(_strokeWidth / 2);
    final total = shares.fold<int>(0, (sum, s) => sum + s.percent);

    var start = -math.pi / 2; // start at the top, go clockwise
    for (final share in shares) {
      if (share.percent == 0) continue; // nothing to draw
      final sweep = 2 * math.pi * share.percent / total;
      final paint = Paint()
        ..color = AppColors.adapt(share.color)
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(arcRect, start, math.max(sweep - _gap, 0.01), false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.shares != shares;
}

// ---------------------------------------------------------------------------
// Supplier performance (progress bars)
// ---------------------------------------------------------------------------

class _SupplierPerformanceCard extends StatelessWidget {
  const _SupplierPerformanceCard({required this.suppliers});

  final List<SupplierScore> suppliers;

  @override
  Widget build(BuildContext context) {
    return _Card(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(
        children: [
          for (var i = 0; i < suppliers.length; i++) ...[
            if (i > 0) const SizedBox(height: 16),
            _SupplierBar(score: suppliers[i]),
          ],
        ],
      ),
    );
  }
}

class _SupplierBar extends StatelessWidget {
  const _SupplierBar({required this.score});

  final SupplierScore score;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              score.name,
              style: GoogleFonts.dmSans(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.text,
              ),
            ),
            Text(
              '${score.highPercent}%',
              style: GoogleFonts.dmSans(
                fontSize: 13,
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
              Container(height: 7, color: AppColors.adapt(const Color(0xFFD9F5E2))),
              FractionallySizedBox(
                widthFactor: score.highPercent / 100,
                child: Container(height: 7, color: AppColors.adapt(score.color)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Insights
// ---------------------------------------------------------------------------

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.item});

  final InsightItem item;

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
            Container(width: 3.5, color: AppColors.adapt(item.accent)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                child: Text(
                  item.text,
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    height: 1.45,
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
