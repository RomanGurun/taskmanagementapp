/// Status filter applied to the task list.
enum StatusFilter { all, pending, completed }

extension StatusFilterX on StatusFilter {
  String get label => switch (this) {
        StatusFilter.all => 'All',
        StatusFilter.pending => 'Pending',
        StatusFilter.completed => 'Completed',
      };
}

/// Priority filter applied to the task list.
enum PriorityFilter { all, low, medium, high }

extension PriorityFilterX on PriorityFilter {
  String get label => switch (this) {
        PriorityFilter.all => 'All priorities',
        PriorityFilter.low => 'Low',
        PriorityFilter.medium => 'Medium',
        PriorityFilter.high => 'High',
      };
}

/// Sort options available for the task list.
enum SortOption { dueDate, priority, recent }

extension SortOptionX on SortOption {
  String get label => switch (this) {
        SortOption.dueDate => 'Due date',
        SortOption.priority => 'Priority',
        SortOption.recent => 'Recently added',
      };
}
