import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:tealense/models/dashboard_models.dart';
import 'package:tealense/theme/app_colors.dart';

class GradeFeatureBreakdown extends StatelessWidget {
  const GradeFeatureBreakdown({
    super.key,
    required this.grade,
  });

  final Grade grade;

  List<_GradeFeature> get _features {
    switch (grade) {
      case Grade.high:
        return const [
          _GradeFeature(
            title: 'Leaf appearance',
            description:
            'High-grade tea leaf batches are generally associated '
                'with fresh, well-formed leaf material.',
            icon: Icons.eco_outlined,
            status: _FeatureStatus.positive,
          ),
          _GradeFeature(
            title: 'Colour and freshness',
            description:
            'A vibrant and relatively uniform green appearance is '
                'a desirable quality indicator.',
            icon: Icons.palette_outlined,
            status: _FeatureStatus.positive,
          ),
          _GradeFeature(
            title: 'Leaf uniformity',
            description:
            'Consistent leaf size and suitable two-leaves-and-a-bud '
                'material are generally preferred.',
            icon: Icons.grain_outlined,
            status: _FeatureStatus.positive,
          ),
        ];

      case Grade.medium:
        return const [
          _GradeFeature(
            title: 'Leaf appearance',
            description:
            'The batch may contain a reasonable amount of suitable '
                'leaf material, although overall appearance may be less uniform.',
            icon: Icons.eco_outlined,
            status: _FeatureStatus.positive,
          ),
          _GradeFeature(
            title: 'Leaf uniformity',
            description:
            'Some variation in leaf size, maturity or shape may '
                'be associated with this grade.',
            icon: Icons.compare_arrows_rounded,
            status: _FeatureStatus.warning,
          ),
          _GradeFeature(
            title: 'Quality consistency',
            description:
            'The batch may contain a mixture of desirable and '
                'less desirable leaf characteristics.',
            icon: Icons.tune_rounded,
            status: _FeatureStatus.warning,
          ),
        ];

      case Grade.low:
        return const [
          _GradeFeature(
            title: 'Leaf maturity',
            description:
            'Lower-grade batches may contain a greater proportion '
                'of coarse, mature or oversized leaves.',
            icon: Icons.spa_outlined,
            status: _FeatureStatus.warning,
          ),
          _GradeFeature(
            title: 'Colour and freshness',
            description:
            'Less vibrant colouring or visible yellowing can be '
                'associated with lower-quality leaf material.',
            icon: Icons.palette_outlined,
            status: _FeatureStatus.warning,
          ),
          _GradeFeature(
            title: 'Leaf uniformity',
            description:
            'Greater variation in leaf size, shape or maturity '
                'may affect overall batch consistency.',
            icon: Icons.compare_arrows_rounded,
            status: _FeatureStatus.warning,
          ),
        ];

      case Grade.reject:
        return const [
          _GradeFeature(
            title: 'Overall leaf condition',
            description:
            'Rejected batches may contain deteriorated, damaged '
                'or otherwise unsuitable leaf material.',
            icon: Icons.warning_amber_rounded,
            status: _FeatureStatus.negative,
          ),
          _GradeFeature(
            title: 'Colour and freshness',
            description:
            'Significant discolouration, yellowing or deterioration '
                'may indicate poor leaf condition.',
            icon: Icons.palette_outlined,
            status: _FeatureStatus.negative,
          ),
          _GradeFeature(
            title: 'Batch suitability',
            description:
            'The overall quality may fall below the expected '
                'standard for normal processing.',
            icon: Icons.block_outlined,
            status: _FeatureStatus.negative,
          ),
        ];
    }
  }

  String get _gradeLabel {
    switch (grade) {
      case Grade.high:
        return 'HIGH';
      case Grade.medium:
        return 'MEDIUM';
      case Grade.low:
        return 'LOW';
      case Grade.reject:
        return 'REJECT';
    }
  }

  @override
  Widget build(BuildContext context) {
    final features = _features;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.divider,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.adapt(
                    const Color(0xFFE5F4E9),
                  ),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.manage_search_rounded,
                  color: AppColors.forest,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Grade Feature Breakdown',
                      style: GoogleFonts.dmSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Typical indicators for $_gradeLabel grade',
                      style: GoogleFonts.dmSans(
                        fontSize: 11.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          for (int i = 0; i < features.length; i++) ...[
            _FeatureRow(feature: features[i]),

            if (i != features.length - 1) ...[
              const SizedBox(height: 14),
              Divider(
                height: 1,
                color: AppColors.divider,
              ),
              const SizedBox(height: 14),
            ],
          ],

          const SizedBox(height: 18),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.dashboardBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 17,
                  color: AppColors.muted,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'These are general quality indicators associated '
                        'with the predicted grade. They are not individual '
                        'features detected or verified by the AI model '
                        'in this photograph.',
                    style: GoogleFonts.dmSans(
                      fontSize: 11,
                      height: 1.5,
                      color: const Color(0xFF4B5563),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _FeatureStatus {
  positive,
  warning,
  negative,
}

class _GradeFeature {
  const _GradeFeature({
    required this.title,
    required this.description,
    required this.icon,
    required this.status,
  });

  final String title;
  final String description;
  final IconData icon;
  final _FeatureStatus status;
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.feature,
  });

  final _GradeFeature feature;

  Color get _statusColor {
    switch (feature.status) {
      case _FeatureStatus.positive:
        return const Color(0xFF268451);
      case _FeatureStatus.warning:
        return const Color(0xFFB7791F);
      case _FeatureStatus.negative:
        return const Color(0xFFB54747);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _statusColor;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            feature.icon,
            size: 19,
            color: color,
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                feature.title,
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                feature.description,
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  height: 1.5,
                  color: const Color(0xFF4B5563),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}