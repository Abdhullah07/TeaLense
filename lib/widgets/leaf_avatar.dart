import 'package:flutter/material.dart';
import 'package:tealense/theme/app_colors.dart';

/// Round 2x2 green tile avatar used for each scanned batch.
class LeafAvatar extends StatelessWidget {
  const LeafAvatar({super.key, required this.seed, this.size = 52});

  final int seed;
  final double size;

  static const _greens = [
    Color(0xFF1E5038),
    Color(0xFF3C8A64),
    Color(0xFF7CC49C),
    Color(0xFF12301F),
  ];

  Color _c(int i) => _greens[(i + seed) % _greens.length];

  Widget _cell(int i) =>
      Expanded(child: ColoredBox(color: _c(i), child: const SizedBox.expand()));

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Container(
        width: size,
        height: size,
        color: AppColors.surface,
        child: Column(
          children: [
            Expanded(
              child: Row(children: [_cell(0), const SizedBox(width: 2), _cell(1)]),
            ),
            const SizedBox(height: 2),
            Expanded(
              child: Row(children: [_cell(2), const SizedBox(width: 2), _cell(3)]),
            ),
          ],
        ),
      ),
    );
  }
}
