import 'package:intl/intl.dart';

final DateFormat _dateFormat = DateFormat('MMM d, yyyy');

String formatDate(DateTime date) => _dateFormat.format(date);
