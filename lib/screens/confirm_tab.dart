import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:tealense/models/scan_models.dart';
import 'package:tealense/theme/app_colors.dart';
import 'package:tealense/widgets/app_top_bar.dart';

/// Shown after a photo is captured or picked from the gallery.
class ConfirmTab extends StatelessWidget {
  const ConfirmTab({
    super.key,
    required this.photo,
    required this.onRetake,
    required this.onAnalyze,
  });

  final XFile? photo;

  /// Called by the back arrow and the Retake button. Goes back to the
  /// scan screen and discards the photo.
  final VoidCallback onRetake;

  /// Called by the Analyze button. Opens the Analyzing screen.
  final VoidCallback onAnalyze;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.dashboardBg,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Header(onBack: onRetake),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
              child: Column(
                children: [
                  AspectRatio(
                    aspectRatio: 0.8,
                    child: _PhotoPreview(photo: photo),
                  ),
                  const SizedBox(height: 16),
                  const _QualityCard(checks: ScanDefaults.qualityChecks),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 54,
                          child: OutlinedButton.icon(
                            onPressed: onRetake,
                            icon: const Icon(Icons.replay_rounded, size: 18),
                            label: Text(
                              'Retake',
                              style: GoogleFonts.dmSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.surface,
                              foregroundColor: AppColors.text,
                              side: BorderSide(color: AppColors.divider),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 54,
                          child: FilledButton.icon(
                            onPressed: onAnalyze,
                            icon: const Icon(Icons.auto_awesome, size: 18),
                            label: Text(
                              'Analyze',
                              style: GoogleFonts.dmSans(
                                fontSize: 14,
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CAPTURE',
                      style: GoogleFonts.dmSans(
                        color: AppColors.mint,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Preview & Confirm',
                      style: GoogleFonts.dmSerifDisplay(
                        color: Colors.white,
                        fontSize: 26,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${ScanDefaults.batchLabel} · ${ScanDefaults.supplier}',
                      style: GoogleFonts.dmSans(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PhotoPreview extends StatelessWidget {
  const _PhotoPreview({required this.photo});

  final XFile? photo;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (photo != null)
              Image.file(File(photo!.path), fit: BoxFit.cover),
            Positioned(
              left: 22,
              bottom: 20,
              child: Text(
                '${ScanDefaults.batchLabel} · ${ScanDefaults.dateLabel()}',
                style: GoogleFonts.dmSans(
                  color: Colors.white,
                  fontSize: 11.5,
                  shadows: [
                    Shadow(color: AppColors.text2, blurRadius: 4),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QualityCard extends StatelessWidget {
  const _QualityCard({required this.checks});

  final List<QualityCheck> checks;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Image quality check',
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 18,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < checks.length; i++) ...[
            if (i > 0) Divider(height: 1, color: AppColors.divider),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    checks[i].label,
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: AppColors.text,
                    ),
                  ),
                  Text(
                    checks[i].value,
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: checks[i].level.color,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
