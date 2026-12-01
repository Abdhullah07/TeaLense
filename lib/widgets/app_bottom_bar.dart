import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tealense/theme/app_colors.dart';

/// The bottom navigation bar: Home, Suppliers, camera button, Reports, History.
/// Pass currentIndex -1 when no tab should be highlighted.

class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    required this.currentIndex,
    required this.onSelect,
    required this.onScan,
    required this.scanActive,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onScan;
  final bool scanActive;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: SizedBox(
        height: 76,
        child: Row(
          children: [
            _NavItem(
              label: 'Home',
              icon: Icons.home_outlined,
              activeIcon: Icons.home_rounded,
              selected: currentIndex == 0,
              onTap: () => onSelect(0),
            ),
            _NavItem(
              label: 'Suppliers',
              icon: Icons.people_outline_rounded,
              activeIcon: Icons.people_rounded,
              selected: currentIndex == 1,
              onTap: () => onSelect(1),
            ),
            Expanded(
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surface,
                    border: Border.all(
                      color: scanActive ? AppColors.forest : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Material(
                    color: AppColors.forest,
                    shape: const CircleBorder(),
                    elevation: scanActive ? 0 : 4,
                    shadowColor: Colors.black38,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onScan,
                      child: const SizedBox(
                        width: 56,
                        height: 56,
                        child: Icon(
                          Icons.photo_camera_outlined,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            _NavItem(
              label: 'Reports',
              icon: Icons.bar_chart_rounded,
              activeIcon: Icons.bar_chart_rounded,
              selected: currentIndex == 2,
              onTap: () => onSelect(2),
            ),
            _NavItem(
              label: 'History',
              icon: Icons.access_time_rounded,
              activeIcon: Icons.access_time_filled_rounded,
              selected: currentIndex == 3,
              onTap: () => onSelect(3),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.accent : AppColors.muted;
    return Expanded(
      child: InkResponse(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? activeIcon : icon, color: color, size: 25),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.dmSans(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
