import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class MetaBadge extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? iconColor;
  final bool highlight;

  const MetaBadge({
    super.key,
    required this.icon,
    required this.text,
    this.iconColor,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final accent = iconColor ?? AppColors.inkSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: highlight ? AppColors.accentSoft : AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: highlight
              ? AppColors.accent.withValues(alpha: 0.45)
              : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: accent),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
              color: highlight ? AppColors.accent : AppColors.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
