import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tealense/theme/app_colors.dart';
import 'package:tealense/widgets/app_top_bar.dart';

enum _CameraStatus { idle, initializing, ready, unavailable }

class ScanTab extends StatefulWidget {
  const ScanTab({
    super.key,
    required this.onBack,
    required this.onPhoto,
    required this.active,
  });

  final VoidCallback onBack;

  /// Called with the photo after Capture or Gallery.
  final ValueChanged<XFile> onPhoto;

  /// True while this tab is the one on screen. The camera only runs then.
  final bool active;

  @override
  State<ScanTab> createState() => _ScanTabState();
}

class _ScanTabState extends State<ScanTab> with WidgetsBindingObserver {
  static const _tips = [
    'Place leaves flat on a clean surface',
    'Avoid overlapping or clumping leaves',
    'Ensure good, even lighting — avoid shadows',
    'Fill the frame with the leaf sample',
  ];

  final _picker = ImagePicker();
  CameraController? _controller;
  _CameraStatus _status = _CameraStatus.idle;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.active) _initCamera();
  }

  @override
  void didUpdateWidget(covariant ScanTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _initCamera();
    } else if (!widget.active && oldWidget.active) {
      _releaseCamera();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.active) return;
    if (state == AppLifecycleState.inactive) {
      _releaseCamera();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    if (_controller != null) return;
    setState(() => _status = _CameraStatus.initializing);

    CameraController? controller;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) setState(() => _status = _CameraStatus.unavailable);
        return;
      }
      final description = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      controller = CameraController(
        description,
        ResolutionPreset.high,
        enableAudio: false,
      );
      _controller = controller;
      await controller.initialize(); // asks for camera permission if needed

      if (!mounted) {
        controller.dispose();
        return;
      }
      if (_controller != controller) return; // released while initialising
      setState(() => _status = _CameraStatus.ready);
    } on CameraException {
      // Permission denied or camera unavailable.
      if (_controller == controller) _controller = null;
      controller?.dispose();
      if (mounted) setState(() => _status = _CameraStatus.unavailable);
    }
  }

  void _releaseCamera() {
    final controller = _controller;
    _controller = null;
    if (mounted) setState(() => _status = _CameraStatus.idle);
    // Dispose after the preview widget has left the tree.
    WidgetsBinding.instance.addPostFrameCallback((_) => controller?.dispose());
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        controller.value.isTakingPicture) {
      return;
    }
    try {
      final file = await controller.takePicture();
      if (mounted) widget.onPhoto(file);
    } on CameraException {
      if (mounted) _showMessage('Could not take the picture. Try again.');
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );
      if (file != null && mounted) widget.onPhoto(file);
    } catch (_) {
      if (mounted) _showMessage('Could not open the gallery.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cameraReady = _status == _CameraStatus.ready;

    return ColoredBox(
      color: AppColors.dashboardBg,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Header(onBack: widget.onBack),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              child: Column(
                children: [
                  AspectRatio(
                    aspectRatio: 0.8,
                    child: _CameraFrame(
                      status: _status,
                      controller: _controller,
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final tip in _tips) ...[
                    _TipRow(text: tip),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _CaptureButton(
                          enabled: cameraReady,
                          onPressed: _capture,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _GalleryButton(onPressed: _pickFromGallery),
                      ),
                    ],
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
  const _Header({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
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
          const AppTopBar(),
          const SizedBox(height: 20),
          Row(
            children: [
              Material(
                color: Colors.white.withValues(alpha: 0.12),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onBack,
                  child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'NEW ASSESSMENT',
                    style: GoogleFonts.dmSans(
                      color: AppColors.mint,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Scan Tea Leaves',
                    style: GoogleFonts.dmSerifDisplay(
                      color: Colors.white,
                      fontSize: 26,
                      height: 1.15,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The rounded viewfinder: live camera, the chosen photo, or a message.
class _CameraFrame extends StatelessWidget {
  const _CameraFrame({
    required this.status,
    required this.controller,
  });

  final _CameraStatus status;
  final CameraController? controller;

  Widget _content() {
    final c = controller;
    if (status == _CameraStatus.ready && c != null && c.value.isInitialized) {
      final size = c.value.previewSize!;
      // The preview size is reported in landscape, so swap width and height.
      return FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: size.height,
          height: size.width,
          child: CameraPreview(c),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.35),
            radius: 0.95,
            colors: [Color(0xFF2A5A47), Color(0xFF173D2D), Color(0xFF0C2218)],
            stops: [0, 0.55, 1],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _content(),
            const CustomPaint(painter: _CornerBracketsPainter()),
            if (status == _CameraStatus.initializing)
              Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.mint,
                ),
              ),
            if (status == _CameraStatus.unavailable)
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 26),
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      'CAMERA UNAVAILABLE OR PERMISSION DENIED — USE GALLERY INSTEAD.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.dmSans(
                        color: AppColors.mint,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        height: 1.5,
                      ),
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

/// Draws the four rounded corner brackets of the viewfinder.
class _CornerBracketsPainter extends CustomPainter {
  const _CornerBracketsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 16.0;
    const len = 34.0;
    const r = 14.0;

    final paint = Paint()
      ..color = const Color(0xFF4F8F75).withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    const l = inset;
    const t = inset;
    final right = size.width - inset;
    final bottom = size.height - inset;

    final tl = Path()
      ..moveTo(l, t + len)
      ..lineTo(l, t + r)
      ..arcTo(Rect.fromLTWH(l, t, 2 * r, 2 * r), math.pi, math.pi / 2, false)
      ..lineTo(l + len, t);

    final tr = Path()
      ..moveTo(right - len, t)
      ..lineTo(right - r, t)
      ..arcTo(
        Rect.fromLTWH(right - 2 * r, t, 2 * r, 2 * r),
        -math.pi / 2,
        math.pi / 2,
        false,
      )
      ..lineTo(right, t + len);

    final br = Path()
      ..moveTo(right, bottom - len)
      ..lineTo(right, bottom - r)
      ..arcTo(
        Rect.fromLTWH(right - 2 * r, bottom - 2 * r, 2 * r, 2 * r),
        0,
        math.pi / 2,
        false,
      )
      ..lineTo(right - len, bottom);

    final bl = Path()
      ..moveTo(l + len, bottom)
      ..lineTo(l + r, bottom)
      ..arcTo(
        Rect.fromLTWH(l, bottom - 2 * r, 2 * r, 2 * r),
        math.pi / 2,
        math.pi / 2,
        false,
      )
      ..lineTo(l, bottom - len);

    for (final path in [tl, tr, br, bl]) {
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TipRow extends StatelessWidget {
  const _TipRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: AppColors.adapt(Color(0xFF3F8F68)),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.dmSans(fontSize: 12.5, color: AppColors.text),
            ),
          ),
        ],
      ),
    );
  }
}

class _CaptureButton extends StatelessWidget {
  const _CaptureButton({required this.enabled, required this.onPressed});

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: FilledButton.icon(
        onPressed: enabled ? onPressed : null,
        icon: const Icon(Icons.photo_camera_outlined, size: 18),
        label: Text(
          'Capture',
          style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.forest,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFF8FA89C),
          disabledForegroundColor: Colors.white,
          shape: const StadiumBorder(),
        ),
      ),
    );
  }
}

class _GalleryButton extends StatelessWidget {
  const _GalleryButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.image_outlined, size: 18),
        label: Text(
          'Gallery',
          style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.text,
          side: BorderSide(color: AppColors.divider),
          shape: const StadiumBorder(),
        ),
      ),
    );
  }
}
