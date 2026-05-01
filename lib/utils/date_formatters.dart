import 'package:intl/intl.dart';

final DateFormat _ruDate = DateFormat('dd.MM.yyyy');

String formatRuDate(DateTime date) => _ruDate.format(date);
