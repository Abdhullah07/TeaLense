
import 'package:flutter/material.dart';
import 'package:tealense/models/batch_result.dart';
import 'package:tealense/state/history_store.dart';
import 'package:tealense/screens/batch_result_screen.dart';
import 'package:tealense/widgets/tap_row.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tealense/models/dashboard_models.dart';
import 'package:tealense/screens/settings_screen.dart';
import 'package:tealense/theme/app_colors.dart';
import 'package:tealense/services/auth_service.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({
    super.key,
    required this.onScan,
    required this.onSuppliers,
    required this.onReports,
  });

  final VoidCallback onScan;
  final VoidCallback onSuppliers;
  final VoidCallback onReports;

  @override
  Widget build(BuildContext context) {
    // Rebuilds when scans are saved, edited or deleted.
    return ListenableBuilder(
      listenable: HistoryStore.instance,
      builder: (context, _) =>
          _buildBody(context, HistoryStore.instance.todayStats()),
    );
  }

  Widget _buildBody(BuildContext context, DashboardStats stats) {
    return ColoredBox(
      color: AppColors.dashboardBg,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Header(stats: stats),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionLabel('Quick actions'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _QuickAction(
                        label: 'Scan Leaves',
                        icon: Icons.photo_camera_outlined,
                        circleColor: AppColors.adapt(const Color(0xFFD9F7E3)),
                        iconColor: AppColors.adapt(const Color(0xFF1F7A4D)),
                        onTap: onScan,
                      ),
                      const SizedBox(width: 12),
                      _QuickAction(
                        label: 'Suppliers',
                        icon: Icons.group_outlined,
                        circleColor: AppColors.adapt(const Color(0xFFDCE8FF)),
                        iconColor: AppColors.adapt(const Color(0xFF2F57B5)),
                        onTap: onSuppliers,
                      ),
                      const SizedBox(width: 12),
                      _QuickAction(
                        label: 'Reports',
                        icon: Icons.bar_chart_rounded,
                        circleColor: AppColors.adapt(const Color(0xFFFFF1C2)),
                        iconColor: AppColors.adapt(const Color(0xFFB07A00)),
                        onTap: onReports,
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  const _SectionLabel("Today's summary"),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _SummaryTile(
                        value: stats.highCount,
                        label: 'High',
                        background: AppColors.adapt(const Color(0xFFDDF8E5)),
                        foreground: AppColors.adapt(const Color(0xFF1F7A4D)),
                      ),
                      const SizedBox(width: 12),
                      _SummaryTile(
                        value: stats.mediumCount,
                        label: 'Medium',
                        background: AppColors.adapt(const Color(0xFFFFF1C2)),
                        foreground: AppColors.adapt(const Color(0xFF8A6A00)),
                      ),
                      const SizedBox(width: 12),
                      _SummaryTile(
                        value: stats.lowRejectCount,
                        label: 'Low / Reject',
                        background: AppColors.adapt(const Color(0xFFFFDFDF)),
                        foreground: AppColors.adapt(const Color(0xFF9B1C1C)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  const _SectionLabel('Recent activity'),
                  const SizedBox(height: 12),
                  ListenableBuilder(
                    listenable: HistoryStore.instance,
                    builder: (context, _) => _RecentActivity(
                      batches: HistoryStore.instance.recentBatches(),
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
// Header
// ---------------------------------------------------------------------------

class _Header extends StatelessWidget {
  const _Header({required this.stats});

  final DashboardStats stats;

  static const _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  String _greeting(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final date =
        '${_days[now.weekday - 1]}, ${now.day} ${_months[now.month - 1]} ${now.year}';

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
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.eco_outlined,
                  size: 20,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TeaLense',
                      style: GoogleFonts.dmSans(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'AI-Powered Raw Leaf Quality Grading · ${SampleData.factoryName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSans(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _HeaderIconButton(
                icon: Icons.settings_outlined,
                onTap: () => openSettings(context),
              ),
              const SizedBox(width: 8),
              _HeaderIconButton(
                icon: Icons.logout_rounded,
                onTap: () async {
                  await AuthService.instance.signOut();
                  if (!context.mounted) return;
                  Navigator.of(context).pushNamedAndRemoveUntil(
                    '/signin',
                        (route) => false,
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            SampleData.factoryName.toUpperCase(),
            style: GoogleFonts.dmSans(
              color: AppColors.mint,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${_greeting(now.hour)}, ${SampleData.userName}',
            style: GoogleFonts.dmSerifDisplay(
              color: Colors.white,
              fontSize: 30,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            date,
            style: GoogleFonts.dmSans(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: AppColors.liveDot,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'LIVE INTAKE',
                style: GoogleFonts.dmSans(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _StatCard(value: '${stats.scansToday}', label: 'SCANS TODAY'),
              const SizedBox(width: 10),
              _StatCard(
                value: stats.scansToday == 0 ? '—' : '${stats.avgConfidence}%',
                label: 'AVG CONFIDENCE',
              ),
              const SizedBox(width: 10),
              _StatCard(
                value: stats.scansToday == 0 ? '—' : '${stats.highGradePercent}%',
                label: 'HIGH GRADE',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.12),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 19, color: Colors.white),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: GoogleFonts.dmSerifDisplay(
                color: Colors.white,
                fontSize: 30,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.dmSans(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.9,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Body sections
// ---------------------------------------------------------------------------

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

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.label,
    required this.icon,
    required this.circleColor,
    required this.iconColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color circleColor;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: AppColors.divider),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 16, 10, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: circleColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 20, color: iconColor),
                ),
                const SizedBox(height: 14),
                Text(
                  label,
                  style: GoogleFonts.dmSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.value,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final int value;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 10, 16),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$value',
              style: GoogleFonts.dmSerifDisplay(
                color: foreground,
                fontSize: 34,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.dmSans(
                color: foreground.withValues(alpha: 0.8),
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentActivity extends StatelessWidget {
  const _RecentActivity({required this.batches});

  final List<ScanBatch> batches;

  @override
  Widget build(BuildContext context) {
    if (batches.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.divider),
        ),
        child: Text(
          'No scans yet. Tap Scan Leaves to grade your first batch.',
          textAlign: TextAlign.center,
          style: GoogleFonts.dmSans(
            fontSize: 13,
            height: 1.4,
            color: AppColors.muted,
          ),
        ),
      );
    }
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          for (var i = 0; i < batches.length; i++) ...[
            if (i > 0) Divider(height: 1, color: AppColors.divider),
            TapRow(onTap: () => openBatchResult(context, BatchResult.fromBatch(batches[i])), child: _BatchRow(batch: batches[i], index: i)),
          ],
        ],
      ),
    );
  }
}

class _BatchRow extends StatelessWidget {
  const _BatchRow({required this.batch, required this.index});

  final ScanBatch batch;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          _LeafAvatar(seed: index),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Batch #${batch.number.toString().padLeft(3, '0')}',
                  style: GoogleFonts.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${batch.supplier} · ${batch.time}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    fontSize: 12.5,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: batch.grade.background,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  batch.grade.label,
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: batch.grade.foreground,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${batch.confidence}%',
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Round 2x2 green tile avatar used for each batch.
class _LeafAvatar extends StatelessWidget {
  const _LeafAvatar({required this.seed});

  final int seed;

  static const _greens = [
    Color(0xFF1E5038),
    Color(0xFF3C8A64),
    Color(0xFF7CC49C),
    Color(0xFF12301F),
  ];

  Color _c(int i) => _greens[(i + seed) % _greens.length];

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Container(
        width: 52,
        height: 52,
        color: AppColors.surface,
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(child: ColoredBox(color: _c(0), child: const SizedBox.expand())),
                  const SizedBox(width: 2),
                  Expanded(child: ColoredBox(color: _c(1), child: const SizedBox.expand())),
                ],
              ),
            ),
            const SizedBox(height: 2),
            Expanded(
              child: Row(
                children: [
                  Expanded(child: ColoredBox(color: _c(2), child: const SizedBox.expand())),
                  const SizedBox(width: 2),
                  Expanded(child: ColoredBox(color: _c(3), child: const SizedBox.expand())),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
