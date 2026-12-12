import 'package:flutter/material.dart';

/// Compact pill indicating whether a task is Pending or Completed.
class StatusBadge extends StatelessWidget {
  const StatusBadge({required this.isCompleted, super.key});

  final bool isCompleted;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;

    final (foreground, background, icon, label) = isCompleted
        ? (
            isDark ? const Color(0xFF81C784) : const Color(0xFF2E7D32),
            isDark ? const Color(0xFF1B3A1D) : const Color(0xFFE8F5E9),
            Icons.check_circle_outline_rounded,
            'Completed',
          )
        : (
            colorScheme.primary,
            colorScheme.primaryContainer.withValues(
              alpha: isDark ? 0.35 : 0.65,
            ),
            Icons.schedule_rounded,
            'Pending',
          );

    return Semantics(
      label: 'Status: $label',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
