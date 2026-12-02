import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// High-contrast primary CTA button with guaranteed 48dp+ touch height.
class PrimaryActionButton extends StatelessWidget {
  const PrimaryActionButton({
    required this.label,
    required this.onPressed,
    this.trailingIcon = Icons.arrow_forward,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(label),
          if (trailingIcon != null) ...<Widget>[
            const SizedBox(width: AppSpacing.sm),
            Icon(trailingIcon, size: 22),
          ],
        ],
      ),
    );
  }
}
