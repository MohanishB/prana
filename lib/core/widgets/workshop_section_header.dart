import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// Heading of a section on the Workshops tab ("Your workshops", "Book a program",
/// "Completed workshops"). One look for all three, so they match in size and are easy
/// to tell apart: a tinted band with an icon and a bold title.
class WorkshopSectionHeader extends StatelessWidget {
  const WorkshopSectionHeader({
    required this.title,
    required this.icon,
    this.topGap = 0,
    super.key,
  });

  final String title;
  final IconData icon;

  /// Extra space above the band (0 for the first section on the screen).
  final double topGap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(top: topGap, bottom: AppSpacing.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: scheme.primaryContainer.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(12),
          border: Border(
            left: BorderSide(color: scheme.primary, width: 4),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: scheme.primary),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                title,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
