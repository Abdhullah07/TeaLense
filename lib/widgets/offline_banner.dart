import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tealense/services/connectivity_monitor.dart';

/// Wraps the whole app. When the phone has no internet, a banner is shown at
/// the top of every screen. When it comes back, a short "Back online"
/// message appears.
///
/// The banner covers the status bar area, so the screen below it is told it
/// has no status bar of its own (otherwise there would be a gap).
class OfflineGate extends StatelessWidget {
  const OfflineGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ConnectivityMonitor.instance,
      builder: (context, _) {
        final monitor = ConnectivityMonitor.instance;
        final offline = !monitor.isOnline;
        final show = offline || monitor.showBackOnline;
        final media = MediaQuery.of(context);

        return Column(
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              alignment: Alignment.topCenter,
              child: show
                  ? _Banner(offline: offline, topInset: media.padding.top)
                  : const SizedBox(width: double.infinity),
            ),
            Expanded(
              child: MediaQuery(
                data: show
                    ? media.copyWith(padding: media.padding.copyWith(top: 0))
                    : media,
                child: child,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.offline, required this.topInset});

  final bool offline;
  final double topInset;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: offline ? const Color(0xFFFF1212) : const Color(0xFF2F6B4D),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(16, topInset + 8, 16, 9),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              offline ? Icons.wifi_off_rounded : Icons.check_circle_outline_rounded,
              size: 18,
              color: Colors.white,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: offline
                  ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "You're offline",
                    style: GoogleFonts.dmSans(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    "Scans are kept on this phone and sync when you're "
                        'back online. Signing in needs the internet.',
                    style: GoogleFonts.dmSans(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 11.5,
                      height: 1.3,
                    ),
                  ),
                ],
              )
                  : Text(
                'Back online. Syncing your data.',
                style: GoogleFonts.dmSans(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}