import 'package:flutter/material.dart';
import 'package:retur/l10n/l10n.dart';
import 'package:retur/models/tripresponse.dart';
import 'package:intl/intl.dart';
import 'package:retur/theme.dart';

import 'leg_card.dart';

class TripCard extends StatelessWidget {
  final TripPattern patterns;
  final double legCardHeight = 23;
  final int legCardThreshold = 4;

  const TripCard({super.key, required this.patterns});

  String utcTohhmm(String utc) {
    DateTime dateTime = DateTime.parse(utc);
    return DateFormat('HH:mm', 'en_US').format(dateTime.toLocal());
  }

  String formatSeconds(AppLocalizations l10n, int? seconds) {
    if (seconds == null) return "";
    Duration duration = Duration(seconds: seconds);
    int minutes = duration.inMinutes;

    return minutes < 60
        ? l10n.minutesShort(minutes)
        : l10n.durationHoursMinutes(minutes ~/ 60, minutes % 60);
  }

  List<Widget> _buildLegCardList(BuildContext context) {
    final accentFill = AppColors.of(context).accentFill;
    var children = <Widget>[];

    for (var i = 0; i < patterns.legs.length; i++) {
      if (i == legCardThreshold && i != patterns.legs.length - 1) {
        children.add(LegCard(
            height: legCardHeight,
            padding: 6,
            color: accentFill.withValues(alpha: 80 / 255),
            child: LegCard.overflowLeg(patterns.legs.length - i, accentFill)));
        break;
      }

      children.add(LegCard.forLeg(patterns.legs[i], height: legCardHeight));
      children.add(const SizedBox(width: 4));
    }
    children.add(const Spacer());
    children.add(Text(
      formatSeconds(context.l10n, patterns.duration),
      style: TextStyle(
          color:
              Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
    ));
    return children;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 15.0),
      child: Padding(
        padding: const EdgeInsets.all(kCardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "${utcTohhmm(patterns.expectedStartTime)} - ${utcTohhmm(patterns.expectedEndTime)}",
            ),
            const SizedBox(height: 10),
            Row(children: _buildLegCardList(context)),
          ],
        ),
      ),
    );
  }
}
