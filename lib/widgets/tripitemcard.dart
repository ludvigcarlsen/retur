import 'package:flutter/material.dart';
import 'package:retur/l10n/l10n.dart';
import 'package:retur/models/tripresponse.dart';
import 'package:retur/theme.dart';
import 'package:retur/utils/trip_time.dart';

import 'leg_card.dart';

class TripCard extends StatelessWidget {
  final TripPattern patterns;
  final double legCardHeight = 23;
  final int legCardThreshold = 4;

  const TripCard({super.key, required this.patterns});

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
    final mins = minutesUntilNow(patterns.expectedStartTime);
    if (mins < kCountdownThresholdMinutes) {
      children.add(const Spacer());
      children.add(Text(
        mins <= 0
            ? context.l10n.countdownNow
            : context.l10n.countdownInMinutes(mins),
        style: TextStyle(
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
      ));
    }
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
              "${hhmm(patterns.expectedStartTime)} - ${hhmm(patterns.expectedEndTime)}",
            ),
            const SizedBox(height: 10),
            Row(children: _buildLegCardList(context)),
          ],
        ),
      ),
    );
  }
}
