import 'package:flutter/material.dart';
import 'package:tealense/models/batch_result.dart';
import 'package:tealense/state/history_focus.dart';
import 'package:tealense/state/history_store.dart';
import 'package:tealense/widgets/batch_actions.dart';
import 'package:tealense/screens/batch_result_screen.dart';
import 'package:tealense/widgets/tap_row.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tealense/models/dashboard_models.dart';
import 'package:tealense/models/history_models.dart';
import 'package:tealense/theme/app_colors.dart';
import 'package:tealense/widgets/app_top_bar.dart';
import 'package:tealense/widgets/leaf_avatar.dart';

/// How the History list is shown.
enum _HistoryView { all, bySupplier }

class HistoryTab extends StatefulWidget {
  const HistoryTab({super.key});

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  final _search = TextEditingController();
  String _query = '';

  _HistoryView _view = _HistoryView.all;

  /// The supplier group that is open in the "By supplier" view.
  String? _expandedKey;

  @override
  void initState() {
    super.initState();
    HistoryStore.instance.addListener(_onStoreChanged);
    HistoryFocus.instance.addListener(_onFocusRequest);
  }

  /// The Suppliers screen asked to see one supplier's batches.
  void _onFocusRequest() {
    final name = HistoryFocus.instance.supplier;
    if (name == null || !mounted) return;
    HistoryFocus.instance.supplier = null;
    _search.clear();
    setState(() {
      _query = '';
      _view = _HistoryView.bySupplier;
      _expandedKey = name.trim().toLowerCase();
    });
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    HistoryStore.instance.removeListener(_onStoreChanged);
    HistoryFocus.instance.removeListener(_onFocusRequest);
    _search.dispose();
    super.dispose();
  }

  List<HistoryEntry> get _filtered {
    final q = _query.trim().toLowerCase();
    final all = HistoryStore.instance.entries;
    if (q.isEmpty) return all;
    return all.where((e) {
      return e.batchLabel.toLowerCase().contains(q) ||
          e.supplier.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final entries = _filtered;

    return ColoredBox(
      color: AppColors.dashboardBg,
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Header(totalScans: HistoryStore.instance.totalScans),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
              child: Column(
                children: [
                  _SearchBar(
                    controller: _search,
                    onChanged: (v) => setState(() => _query = v),
                  ),
                  const SizedBox(height: 12),
                  _ViewToggle(
                    view: _view,
                    onChanged: (v) => setState(() => _view = v),
                  ),
                  const SizedBox(height: 14),
                  if (HistoryStore.instance.syncError != null) ...[
                    _ErrorBanner(message: HistoryStore.instance.syncError!),
                    const SizedBox(height: 14),
                  ],
                  if (HistoryStore.instance.entries.isEmpty)
                    _NoScansState(loaded: HistoryStore.instance.loaded)
                  else if (entries.isEmpty)
                    const _EmptyState()
                  else if (_view == _HistoryView.bySupplier)
                      _SupplierGroups(
                        entries: entries,
                        expandedKey: _expandedKey,
                        // While searching, show every matching batch.
                        forceExpand: _query.trim().isNotEmpty,
                        onToggle: (key) => setState(
                              () => _expandedKey = _expandedKey == key ? null : key,
                        ),
                      )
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
                            for (var i = 0; i < entries.length; i++) ...[
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  color: AppColors.divider,
                                ),
                              TapRow(onTap: () => openBatchResult(context, BatchResult.fromHistory(entries[i])), child: _HistoryRow(entry: entries[i], index: i)),
                            ],
                          ],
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

class _Header extends StatelessWidget {
  const _Header({required this.totalScans});

  final int totalScans;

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
            'SCAN LOGS',
            style: GoogleFonts.dmSans(
              color: AppColors.mint,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'History',
            style: GoogleFonts.dmSerifDisplay(
              color: Colors.white,
              fontSize: 30,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$totalScans total scans',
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

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: GoogleFonts.dmSans(fontSize: 15, color: AppColors.text),
      decoration: InputDecoration(
        hintText: 'Search batch or supplier…',
        hintStyle: GoogleFonts.dmSans(fontSize: 15, color: AppColors.muted),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 15),
        prefixIcon: Icon(
          Icons.search_rounded,
          color: AppColors.muted,
          size: 22,
        ),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
          icon: const Icon(Icons.close_rounded, size: 20),
          color: AppColors.muted,
          onPressed: () {
            controller.clear();
            onChanged('');
          },
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide(color: AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide(color: AppColors.iconGreen, width: 1.5),
        ),
      ),
    );
  }
}

/// Shown while history is loading, or when no batch has been saved yet.
class _NoScansState extends StatelessWidget {
  const _NoScansState({required this.loaded});

  final bool loaded;

  @override
  Widget build(BuildContext context) {
    if (!loaded) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 56),
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: AppColors.iconGreen,
        ),
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          Icon(Icons.history_rounded, size: 40, color: AppColors.muted),
          const SizedBox(height: 12),
          Text(
            'No scans yet',
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 20,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Graded batches you save will appear here.',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.muted),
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
      width: double.infinity,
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
                  'users/{uid}/batches and users/{uid}/batch_photos.',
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

/// "All batches" / "By supplier" switch.
class _ViewToggle extends StatelessWidget {
  const _ViewToggle({required this.view, required this.onChanged});

  final _HistoryView view;
  final ValueChanged<_HistoryView> onChanged;

  Widget _chip(String label, IconData icon, _HistoryView value) {
    final selected = view == value;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.forest : AppColors.fieldFill,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: selected ? Colors.white : AppColors.label,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? Colors.white : AppColors.label,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _chip('All batches', Icons.list_alt_rounded, _HistoryView.all),
        const SizedBox(width: 10),
        _chip('By supplier', Icons.groups_2_outlined, _HistoryView.bySupplier),
      ],
    );
  }
}

/// All batches grouped under their supplier. Tap a supplier to open or close
/// its batches.
class _SupplierGroups extends StatelessWidget {
  const _SupplierGroups({
    required this.entries,
    required this.expandedKey,
    required this.forceExpand,
    required this.onToggle,
  });

  final List<HistoryEntry> entries;
  final String? expandedKey;
  final bool forceExpand;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    // Keeps the order of the newest batch first, so the supplier with the most
    // recent scan is at the top.
    final groups = <String, List<HistoryEntry>>{};
    for (final e in entries) {
      groups.putIfAbsent(e.supplier.trim().toLowerCase(), () => []).add(e);
    }
    final keys = groups.keys.toList();

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          for (var i = 0; i < keys.length; i++) ...[
            if (i > 0) Divider(height: 1, color: AppColors.divider),
            _SupplierGroup(
              items: groups[keys[i]]!,
              expanded: forceExpand || expandedKey == keys[i],
              onToggle: () => onToggle(keys[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _SupplierGroup extends StatelessWidget {
  const _SupplierGroup({
    required this.items,
    required this.expanded,
    required this.onToggle,
  });

  final List<HistoryEntry> items;
  final bool expanded;
  final VoidCallback onToggle;

  String get _initials {
    final parts = items.first.supplier.trim().split(RegExp(r'\s+'));
    if (parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final totalKg = items.fold<int>(0, (sum, e) => sum + e.weightKg);
    final count = items.length;

    return Column(
      children: [
        TapRow(
          onTap: onToggle,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.adapt(const Color(0xFFD9F5E2)),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    _initials,
                    style: GoogleFonts.dmSans(
                      fontSize: 14.5,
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
                        items.first.supplier,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.dmSans(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$count ${count == 1 ? 'batch' : 'batches'} · $totalKg kg',
                        style: GoogleFonts.dmSans(
                          fontSize: 12.5,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final g in const [
                            Grade.high,
                            Grade.medium,
                            Grade.low,
                            Grade.reject,
                          ])
                            if (items.any((e) => e.grade == g))
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: g.background,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${g.label} ${items.where((e) => e.grade == g).length}',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: g.foreground,
                                  ),
                                ),
                              ),
                        ],
                      ),
                    ],
                  ),
                ),
                AnimatedRotation(
                  turns: expanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: expanded
              ? ColoredBox(
            color: AppColors.dashboardBg,
            child: Column(
              children: [
                Divider(height: 1, color: AppColors.divider),
                for (var j = 0; j < items.length; j++) ...[
                  if (j > 0) Divider(height: 1, color: AppColors.divider),
                  TapRow(
                    onTap: () => openBatchResult(
                      context,
                      BatchResult.fromHistory(items[j]),
                    ),
                    child: _HistoryRow(entry: items[j], index: j),
                  ),
                ],
              ],
            ),
          )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Text(
        'No scans match your search',
        style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.muted),
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.entry, required this.index});

  final HistoryEntry entry;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          LeafAvatar(seed: index),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.batchLabel,
                  style: GoogleFonts.dmSans(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  entry.supplier,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: AppColors.text2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.date} · ${entry.time} · ${entry.location} · ${entry.weightKg} kg',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    fontSize: 11,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  color: entry.grade.background,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  entry.grade.label,
                  style: GoogleFonts.dmSans(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: entry.grade.foreground,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${entry.confidence}%',
                style: GoogleFonts.dmSans(
                  fontSize: 11.5,
                  color: AppColors.muted,
                ),
              ),
              if (entry.isCorrected)
                Text(
                  'corrected',
                  style: GoogleFonts.dmSans(
                    fontSize: 10.5,
                    fontStyle: FontStyle.italic,
                    color: AppColors.accent,
                  ),
                ),
            ],
          ),
          BatchActionsMenu(
            entry: entry,
            child: Padding(
              padding: const EdgeInsets.only(left: 6, top: 8, bottom: 8),
              child: Icon(
                Icons.more_vert_rounded,
                size: 20,
                color: AppColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}