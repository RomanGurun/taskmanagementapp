import 'package:intl/intl.dart';

final DateFormat _dateFormat = DateFormat('MMM d, yyyy');
final DateFormat _shortDateFormat = DateFormat('MMM d');

String formatDate(DateTime date) => _dateFormat.format(date);

String formatShortDate(DateTime date) => _shortDateFormat.format(date);

/// Strips the time component so date comparisons are stable.
DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
