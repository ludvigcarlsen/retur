import 'package:intl/intl.dart';

String hhmm(String iso) =>
    DateFormat('HH:mm', 'en_US').format(DateTime.parse(iso).toLocal());

int minutesUntilNow(String iso) =>
    DateTime.parse(iso).toLocal().difference(DateTime.now()).inMinutes;
