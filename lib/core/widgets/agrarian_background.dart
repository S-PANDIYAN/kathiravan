import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Daylight-friendly gradient canvas shared across primary screens.
class AgrarianBackground extends StatelessWidget {
  const AgrarianBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            AppColors.surfaceGradientTop,
            AppColors.surface,
            AppColors.surfaceGradientBottom,
          ],
        ),
      ),
      child: SafeArea(child: child),
    );
  }
}
