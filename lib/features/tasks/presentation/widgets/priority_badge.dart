import 'package:flutter/material.dart';

import '../../domain/entities/task.dart';

/// Small coloured badge that makes priority readable at a glance.
class PriorityBadge extends StatelessWidget {
  const PriorityBadge({required this.priority, super.key});

  final Priority priority;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final (foreground, background) = switch (priority) {
      Priority.low => (
        isDark ? const Color(0xFF81C784) : const Color(0xFF2E7D32),
        isDark ? const Color(0xFF1B3A1D) : const Color(0xFFE8F5E9),
      ),
      Priority.medium => (
        isDark ? const Color(0xFFFFB74D) : const Color(0xFFB26A00),
        isDark ? const Color(0xFF3B2A10) : const Color(0xFFFFF3E0),
      ),
      Priority.high => (
        isDark ? const Color(0xFFE57373) : const Color(0xFFC62828),
        isDark ? const Color(0xFF3D1A1A) : const Color(0xFFFFEBEE),
      ),
    };

    return Semantics(
      label: 'Priority: ${priority.label}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          priority.label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: foreground,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}
