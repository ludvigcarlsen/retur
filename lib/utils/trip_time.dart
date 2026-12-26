import 'package:intl/intl.dart';

String hhmm(String iso) =>
    DateFormat('HH:mm', 'en_US').format(DateTime.parse(iso).toLocal());

String minutesUntil(String iso) {
  final mins = DateTime.parse(iso).toLocal().difference(DateTime.now()).inMinutes;
  return mins <= 0 ? "Now" : "$mins min";
}
