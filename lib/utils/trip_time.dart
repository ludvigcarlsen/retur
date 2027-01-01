import 'package:intl/intl.dart';
import 'package:retur/l10n/l10n.dart';

const int kCountdownThresholdMinutes = 15;

String hhmm(String iso) =>
    DateFormat('HH:mm', 'en_US').format(DateTime.parse(iso).toLocal());

int minutesUntilNow(String iso) =>
    DateTime.parse(iso).toLocal().difference(DateTime.now()).inMinutes;

String departureLabel(AppLocalizations l10n, String iso) {
  final mins = minutesUntilNow(iso);
  if (mins <= 0) return l10n.countdownNow;
  if (mins < kCountdownThresholdMinutes) return l10n.countdownInMinutes(mins);
  return hhmm(iso);
}
