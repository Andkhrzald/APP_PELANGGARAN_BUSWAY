import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_radius.dart';
import '../core/theme/app_typography.dart';

class DocumentSection extends StatelessWidget {
  const DocumentSection({
    super.key,
    required this.title,
    required this.paragraphs,
    this.icon,
    this.bullets = const [],
  });

  final String title;
  final List<String> paragraphs;
  final IconData? icon;
  final List<String> bullets;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (icon != null) ...[
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.blueSoft,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 16, color: AppColors.blue),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: icon == null ? 0 : 5),
                  child: Text(
                    title,
                    style: AppTypography.subtitle.copyWith(fontSize: 14.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < paragraphs.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Text(
              paragraphs[i],
              style: AppTypography.bodyMuted.copyWith(
                color: AppColors.textSecondary,
                height: 1.65,
              ),
            ),
          ],
          if (bullets.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final bullet in bullets)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 7),
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                        color: AppColors.blue,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        bullet,
                        style: AppTypography.bodyMuted.copyWith(height: 1.55),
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
