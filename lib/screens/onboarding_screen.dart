import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tealense/services/auth_service.dart';
import 'package:tealense/state/onboarding_store.dart';

/// The short first-time tutorial (5 pages). It is shown once after the
/// splash screen, and again from Settings > App tour.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.replay = false});

  /// True when opened from Settings: closing it just goes back.
  final bool replay;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _TourPage {
  const _TourPage({
    required this.icon,
    required this.extras,
    required this.title,
    this.body,
    this.bullets,
  });

  final IconData icon;

  /// Two small icons floating around the big one.
  final List<IconData> extras;
  final String title;
  final String? body;
  final List<String>? bullets;
}

const _pages = [
  _TourPage(
    icon: Icons.photo_camera_outlined,
    extras: [Icons.eco_outlined, Icons.auto_awesome],
    title: 'Grade tea leaves in seconds',
    body: 'Take a photo of raw tea leaves and TeaLense grades them as High, '
        'Medium, Low or Reject. The AI runs on your phone, so it works even '
        'without internet.',
  ),
  _TourPage(
    icon: Icons.wb_sunny_outlined,
    extras: [Icons.crop_free_rounded, Icons.layers_outlined],
    title: 'Take a clear photo',
    bullets: [
      'Place the leaves flat on a clean surface',
      'Avoid overlapping or clumped leaves',
      'Use even light and avoid strong shadows',
      'Fill the frame with the leaf sample',
    ],
  ),
  _TourPage(
    icon: Icons.assignment_outlined,
    extras: [Icons.person_outline, Icons.scale_outlined],
    title: 'Add the batch details first',
    body: 'Pick the supplier, then enter the batch number, weight and '
        'location. Add each supplier once in the Suppliers tab, and just pick '
        'them next time.',
  ),
  _TourPage(
    icon: Icons.rule_rounded,
    extras: [Icons.check_circle_outline, Icons.edit_outlined],
    title: 'You have the final say',
    body: 'The AI shows how sure it is and how likely each grade is. If you '
        'disagree, correct the grade. Your answer is saved with the photo and '
        'helps improve the AI over time.',
  ),
  _TourPage(
    icon: Icons.insights_outlined,
    extras: [Icons.groups_2_outlined, Icons.picture_as_pdf_outlined],
    title: 'Track every supplier',
    body: 'See all batches grouped by supplier, check monthly reports, and '
        'share a PDF. Add a recovery email in Settings so you can reset a '
        'forgotten password.',
  ),
];

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  bool get _isLast => _index == _pages.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (widget.replay) {
      Navigator.of(context).pop();
      return;
    }
    await OnboardingStore.markDone();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(
      AuthService.instance.isSignedIn ? '/home' : '/signin',
    );
  }

  void _next() {
    if (_isLast) {
      _finish();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0, 0.5, 1],
            colors: [Color(0xFF2A6E52), Color(0xFF173F2D), Color(0xFF0C2218)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Skip
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 12, 0),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: _isLast ? 0 : 1,
                    child: TextButton(
                      onPressed: _isLast ? null : _finish,
                      child: Text(
                        'Skip',
                        style: GoogleFonts.dmSans(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Pages
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) => _PageView(page: _pages[i]),
                ),
              ),

              // Dots
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _pages.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _index ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _index
                            ? const Color(0xFF6FD4A0)
                            : Colors.white.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),

              // Next / Get started
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 26),
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: FilledButton(
                    onPressed: _next,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF1B4430),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      _isLast
                          ? (widget.replay ? 'Done' : 'Get started')
                          : 'Next',
                      style: GoogleFonts.dmSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageView extends StatelessWidget {
  const _PageView({required this.page});

  final _TourPage page;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 12),
          _Illustration(icon: page.icon, extras: page.extras),
          const SizedBox(height: 32),
          Text(
            page.title,
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSerifDisplay(
              color: Colors.white,
              fontSize: 30,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 16),
          if (page.body != null)
            Text(
              page.body!,
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(
                color: Colors.white.withValues(alpha: 0.82),
                fontSize: 15,
                height: 1.5,
              ),
            ),
          if (page.bullets != null)
            for (final line in page.bullets!)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Color(0xFF6FD4A0),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          line,
                          style: GoogleFonts.dmSans(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontSize: 14.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

/// A big icon in a soft circle, with two small icons around it.
class _Illustration extends StatelessWidget {
  const _Illustration({required this.icon, required this.extras});

  final IconData icon;
  final List<IconData> extras;

  Widget _small(IconData data) => Container(
    width: 46,
    height: 46,
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.16),
      shape: BoxShape.circle,
    ),
    child: Icon(data, size: 22, color: const Color(0xFF6FD4A0)),
  );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 230,
      height: 230,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 210,
            height: 210,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              shape: BoxShape.circle,
            ),
          ),
          Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.13),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 72, color: Colors.white),
          ),
          Positioned(top: 14, right: 22, child: _small(extras[0])),
          Positioned(bottom: 18, left: 18, child: _small(extras[1])),
        ],
      ),
    );
  }
}