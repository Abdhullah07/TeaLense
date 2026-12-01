import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tealense/models/dashboard_models.dart';
import 'package:tealense/models/supplier_models.dart';
import 'package:tealense/state/history_focus.dart';
import 'package:tealense/state/history_store.dart';
import 'package:tealense/state/shell_controller.dart';
import 'package:tealense/state/supplier_store.dart';
import 'package:tealense/theme/app_colors.dart';
import 'package:tealense/widgets/app_top_bar.dart';
import 'package:tealense/widgets/supplier_sheets.dart';
import 'package:tealense/widgets/tap_row.dart';

class SuppliersTab extends StatefulWidget {
  const SuppliersTab({super.key});

  @override
  State<SuppliersTab> createState() => _SuppliersTabState();
}

class _SuppliersTabState extends State<SuppliersTab> {
  /// Id of the supplier whose details are open (only one at a time).
  String? _expandedId;

  void _toggle(String id) =>
      setState(() => _expandedId = _expandedId == id ? null : id);

  Future<void> _delete(Supplier supplier) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Delete ${supplier.name}?',
          style: GoogleFonts.dmSerifDisplay(fontSize: 20, color: AppColors.text),
        ),
        content: Text(
          'The supplier is removed from your list. Batches already saved in '
              'History stay as they are.',
          style: GoogleFonts.dmSans(
            fontSize: 13.5,
            height: 1.4,
            color: AppColors.text2,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel', style: GoogleFonts.dmSans(color: AppColors.label)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB03030),
              foregroundColor: Colors.white,
            ),
            child: Text('Delete', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    SupplierStore.instance.remove(supplier);
    if (mounted) setState(() => _expandedId = null);
    messenger.showSnackBar(const SnackBar(content: Text('Supplier deleted')));
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.dashboardBg,
      child: ListenableBuilder(
        // Rebuilds when suppliers change, and when batches are saved,
        // edited or deleted (the numbers come from the saved batches).
        listenable: Listenable.merge([SupplierStore.instance, HistoryStore.instance]),
        builder: (context, _) {
          final suppliers = SupplierStore.instance.suppliers;
          final entries = HistoryStore.instance.entries;
          final syncError = SupplierStore.instance.syncError;

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Header(supplierCount: suppliers.length),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 52,
                        child: FilledButton.icon(
                          onPressed: () => showSupplierFormSheet(context),
                          icon: const Icon(Icons.add_rounded, size: 20),
                          label: Text(
                            'Add supplier',
                            style: GoogleFonts.dmSans(
                              fontSize: 14.5,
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
                      if (syncError != null) ...[
                        const SizedBox(height: 12),
                        _ErrorBanner(message: syncError),
                      ],
                      const SizedBox(height: 16),
                      if (suppliers.isEmpty)
                        const _EmptyState()
                      else
                        Container(
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: Column(
                            children: [
                              for (var i = 0; i < suppliers.length; i++) ...[
                                if (i > 0)
                                  Divider(height: 1, color: AppColors.divider),
                                _SupplierItem(
                                  supplier: suppliers[i],
                                  stats: SupplierStats.compute(
                                    suppliers[i].name,
                                    entries,
                                  ),
                                  expanded: _expandedId == suppliers[i].id,
                                  onToggle: () => _toggle(suppliers[i].id),
                                  onViewBatches: () {
                                    // Open History, grouped, on this supplier.
                                    HistoryFocus.instance.show(suppliers[i].name);
                                    ShellController.instance.goTo(3);
                                  },
                                  onEdit: () => showSupplierFormSheet(
                                    context,
                                    existing: suppliers[i],
                                  ),
                                  onDelete: () => _delete(suppliers[i]),
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.supplierCount});

  final int supplierCount;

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
            'NETWORK',
            style: GoogleFonts.dmSans(
              color: AppColors.mint,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'All Suppliers',
            style: GoogleFonts.dmSerifDisplay(
              color: Colors.white,
              fontSize: 30,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${SampleData.factoryName} · $supplierCount '
                '${supplierCount == 1 ? 'supplier' : 'suppliers'}',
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

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          Icon(Icons.group_outlined, size: 40, color: AppColors.muted),
          const SizedBox(height: 12),
          Text(
            'No suppliers yet',
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 20,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Add each supplier once with their phone and location. You can '
                'then pick them when you scan a batch.',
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

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.adapt(const Color(0xFFFFEDED)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, size: 18, color: AppColors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$message\n\nCheck that the Firestore rules allow '
                  'users/{uid}/suppliers.',
              style: GoogleFonts.dmSans(
                fontSize: 12,
                height: 1.4,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SupplierItem extends StatelessWidget {
  const _SupplierItem({
    required this.supplier,
    required this.stats,
    required this.expanded,
    required this.onToggle,
    required this.onViewBatches,
    required this.onEdit,
    required this.onDelete,
  });

  final Supplier supplier;
  final SupplierStats stats;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onViewBatches;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TapRow(
          onTap: onToggle,
          child: _SupplierRow(supplier: supplier, stats: stats),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: expanded
              ? _DetailPanel(
            supplier: supplier,
            stats: stats,
            onViewBatches: onViewBatches,
            onEdit: onEdit,
            onDelete: onDelete,
          )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class _SupplierRow extends StatelessWidget {
  const _SupplierRow({required this.supplier, required this.stats});

  final Supplier supplier;
  final SupplierStats stats;

  @override
  Widget build(BuildContext context) {
    final summary = stats.deliveries == 0
        ? 'No deliveries yet'
        : '${stats.deliveries} ${stats.deliveries == 1 ? 'delivery' : 'deliveries'}'
        ' · ${stats.highPercent}% high';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.adapt(const Color(0xFFD9F5E2)),
              shape: BoxShape.circle,
            ),
            child: Text(
              supplier.initials,
              style: GoogleFonts.dmSans(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.adapt(const Color(0xFF2F6B4D)),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  supplier.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  summary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: stats.rating.background,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              stats.rating.label,
              style: GoogleFonts.dmSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: stats.rating.foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Details shown under a supplier when its row is tapped.
/// Colours follow the supplier's rating (Top, Good, Fair, Low, Poor, New).
class _DetailPanel extends StatelessWidget {
  const _DetailPanel({
    required this.supplier,
    required this.stats,
    required this.onViewBatches,
    required this.onEdit,
    required this.onDelete,
  });

  final Supplier supplier;
  final SupplierStats stats;
  final VoidCallback onViewBatches;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final rating = stats.rating;
    final months = SupplierStats.recentMonthLabels();
    final hasData = stats.deliveries > 0;

    return Container(
      width: double.infinity,
      color: rating.panelBackground,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: rating.background,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  supplier.initials,
                  style: GoogleFonts.dmSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: rating.foreground,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      supplier.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSerifDisplay(
                        fontSize: 20,
                        color: AppColors.text,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${supplier.location} · ${supplier.phone}',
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
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _StatCard(value: '${stats.deliveries}', label: 'DELIVERIES'),
              const SizedBox(width: 10),
              _StatCard(
                value: hasData ? '${stats.highPercent}%' : '—',
                label: 'HIGH RATE',
              ),
              const SizedBox(width: 10),
              _StatCard(
                value: hasData ? '${stats.rejectPercent}%' : '—',
                label: 'REJECT RATE',
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'SIX-MONTH TREND',
            style: GoogleFonts.dmSans(
              color: AppColors.muted,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < months.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _TrendRow(
              month: months[i],
              value: stats.trend[i],
              color: rating.barColor,
              track: rating.barTrack,
            ),
          ],
          if (!hasData) ...[
            const SizedBox(height: 14),
            Text(
              'No batches from this supplier yet. The numbers fill in as you '
                  'scan and save their batches.',
              style: GoogleFonts.dmSans(
                fontSize: 12,
                height: 1.4,
                color: AppColors.muted,
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (hasData) ...[
            SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton.icon(
                onPressed: onViewBatches,
                icon: const Icon(Icons.history_rounded, size: 18),
                label: Text(
                  'View ${stats.deliveries} '
                      '${stats.deliveries == 1 ? 'batch' : 'batches'} in History',
                  style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.forest,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text(
                    'Edit',
                    style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.text,
                    side: BorderSide(color: AppColors.divider),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: Text(
                    'Delete',
                    style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFD64545),
                    side: BorderSide(color: AppColors.divider),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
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
        padding: const EdgeInsets.fromLTRB(14, 14, 8, 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: GoogleFonts.dmSerifDisplay(
                fontSize: 24,
                color: AppColors.text,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.dmSans(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.9,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrendRow extends StatelessWidget {
  const _TrendRow({
    required this.month,
    required this.value,
    required this.color,
    required this.track,
  });

  final String month;

  /// High-grade percentage for the month, or null if there were no batches.
  final int? value;
  final Color color;
  final Color track;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 36,
          child: Text(
            month,
            style: GoogleFonts.dmSans(fontSize: 12.5, color: AppColors.label),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Stack(
              children: [
                Container(height: 7, color: track),
                if (value != null)
                  FractionallySizedBox(
                    widthFactor: (value! / 100).clamp(0.0, 1.0),
                    child: Container(height: 7, color: color),
                  ),
              ],
            ),
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(
            value == null ? '—' : '$value%',
            textAlign: TextAlign.right,
            style: GoogleFonts.dmSans(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: value == null ? AppColors.muted : AppColors.text,
            ),
          ),
        ),
      ],
    );
  }
}