import 'package:flutter/material.dart';
import 'package:retur/models/journey.dart';
import 'package:retur/models/trip_filter.dart';
import 'package:retur/widgets/medium_widget_preview.dart';
import 'package:retur/widgets/trip_builder.dart';

class JourneyWidgetPreview extends StatelessWidget {
  const JourneyWidgetPreview({
    super.key,
    required this.fromName,
    required this.toName,
    required this.from,
    required this.to,
    required this.filter,
    this.includeFirstWalk = true,
  });

  final String fromName;
  final String toName;
  final StopPlace? from;
  final StopPlace? to;
  final TripFilter filter;
  final bool includeFirstWalk;

  @override
  Widget build(BuildContext context) {
    return TripBuilder(
      from: from,
      to: to,
      filter: filter,
      builder: (context, snap) => MediumWidgetPreview(
        fromName: fromName,
        toName: toName,
        loading: snap.connectionState == ConnectionState.waiting,
        pattern: firstPattern(snap.data, includeFirstWalk: includeFirstWalk),
      ),
    );
  }
}
