import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// Audio guidance trigger bar ("கேட்க அழுத்தவும்") for low-literacy accessibility.
class AudioPromptBar extends StatelessWidget {
  const AudioPromptBar({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          border: Border.all(color: AppColors.primaryFixed),
        ),
        child: const Row(
          children: <Widget>[
            Icon(Icons.volume_up, color: AppColors.secondary),
            SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text('கேட்க அழுத்தவும் • மொழியைத் தேர்ந்தெடுக்கவும்'),
            ),
            Icon(Icons.graphic_eq, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}
