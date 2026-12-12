import 'package:flutter/material.dart';

import '../../domain/entities/task_filters.dart';

/// Status chips, priority menu and sorting control for the task list.
class TaskFilterBar extends StatelessWidget {
  const TaskFilterBar({
    required this.statusFilter,
    required this.priorityFilter,
    required this.sortOption,
    required this.onStatusChanged,
    required this.onPriorityChanged,
    required this.onSortChanged,
    required this.hasActiveFilters,
    required this.onClearFilters,
    super.key,
  });

  final StatusFilter statusFilter;
  final PriorityFilter priorityFilter;
  final SortOption sortOption;
  final ValueChanged<StatusFilter> onStatusChanged;
  final ValueChanged<PriorityFilter> onPriorityChanged;
  final ValueChanged<SortOption> onSortChanged;
  final bool hasActiveFilters;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final filter in StatusFilter.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          key: ValueKey('status_filter_${filter.name}'),
                          label: Text(filter.label),
                          selected: statusFilter == filter,
                          showCheckmark: false,
                          onSelected: (_) => onStatusChanged(filter),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (hasActiveFilters)
              TextButton(
                key: const Key('clear_filters_button'),
                onPressed: onClearFilters,
                child: const Text('Clear'),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _FilterMenu<PriorityFilter>(
              key: const Key('priority_filter_button'),
              icon: Icons.flag_outlined,
              selected: priorityFilter,
              values: PriorityFilter.values,
              labelOf: (value) => value.label,
              onSelected: onPriorityChanged,
            ),
            _FilterMenu<SortOption>(
              key: const Key('sort_button'),
              icon: Icons.sort_rounded,
              selected: sortOption,
              values: SortOption.values,
              labelOf: (value) => value.label,
              onSelected: onSortChanged,
            ),
          ],
        ),
      ],
    );
  }
}

class _FilterMenu<T> extends StatelessWidget {
  const _FilterMenu({
    required this.icon,
    required this.selected,
    required this.values,
    required this.labelOf,
    required this.onSelected,
    super.key,
  });

  final IconData icon;
  final T selected;
  final List<T> values;
  final String Function(T value) labelOf;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return PopupMenuButton<T>(
      initialValue: selected,
      tooltip: 'Filter and sort',
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final value in values)
          PopupMenuItem<T>(
            key: ValueKey('filter_option_${value.toString()}'),
            value: value,
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: value == selected
                      ? Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: colorScheme.primary,
                        )
                      : null,
                ),
                Text(labelOf(value)),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: colorScheme.onSurfaceVariant),
            const SizedBox(width: 6),
            Text(
              labelOf(selected),
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            Icon(
              Icons.arrow_drop_down_rounded,
              size: 20,
              color: colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
