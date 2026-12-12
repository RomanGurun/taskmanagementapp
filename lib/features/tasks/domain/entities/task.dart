import 'package:equatable/equatable.dart';

/// Priority levels supported by a task.
enum Priority { low, medium, high }

extension PriorityX on Priority {
  String get label => switch (this) {
    Priority.low => 'Low',
    Priority.medium => 'Medium',
    Priority.high => 'High',
  };

  /// Higher value means higher priority. Used for sorting.
  int get weight => switch (this) {
    Priority.low => 0,
    Priority.medium => 1,
    Priority.high => 2,
  };
}

/// Core task entity used by the whole application.
///
/// This class is storage agnostic: the data layer is responsible for
/// converting it to and from the local persistence format.
class Task extends Equatable {
  const Task({
    required this.id,
    required this.title,
    this.description = '',
    this.priority = Priority.medium,
    required this.dueDate,
    this.isCompleted = false,
    required this.createdAt,
  });

  static const int maxTitleLength = 100;
  static const int maxDescriptionLength = 300;

  final String id;
  final String title;
  final String description;
  final Priority priority;
  final DateTime dueDate;
  final bool isCompleted;
  final DateTime createdAt;

  bool get isPending => !isCompleted;

  String get statusLabel => isCompleted ? 'Completed' : 'Pending';

  /// Strips the time component so calendar-day comparisons are stable.
  static DateTime normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// Returns `true` when [date] falls before [referenceDate]'s calendar day.
  static bool isDateBeforeToday(DateTime date, [DateTime? referenceDate]) {
    final today = normalizeDate(referenceDate ?? DateTime.now());
    return normalizeDate(date).isBefore(today);
  }

  /// A task is overdue when its due date is before today and it is not done.
  bool get isOverdue => isOverdueAt(DateTime.now());

  /// Deterministic overdue check against [referenceDate].
  bool isOverdueAt(DateTime referenceDate) {
    if (isCompleted) return false;
    return isDateBeforeToday(dueDate, referenceDate);
  }

  Task copyWith({
    String? id,
    String? title,
    String? description,
    Priority? priority,
    DateTime? dueDate,
    bool? isCompleted,
    DateTime? createdAt,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      priority: priority ?? this.priority,
      dueDate: dueDate ?? this.dueDate,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    title,
    description,
    priority,
    dueDate,
    isCompleted,
    createdAt,
  ];
}
