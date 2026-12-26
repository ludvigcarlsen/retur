import 'package:flutter/material.dart';
import 'package:retur/models/journey.dart';
import 'package:retur/models/trip_filter.dart';
import 'package:retur/models/tripresponse.dart';
import 'package:retur/utils/trip_service.dart';
import 'package:retur/widgets/medium_widget_preview.dart';

TripPattern? firstPattern(TripResponse? resp, {bool includeFirstWalk = true}) {
  final patterns = resp?.data.trip.tripPatterns ?? const [];
  if (patterns.isEmpty) return null;
  final first = patterns.first;
  return includeFirstWalk ? first : (first.withoutAccessWalk() ?? first);
}

/// A [MediumWidgetPreview] that resolves its own live departures for a journey.
/// Shared by the Journeys hero and the Routine promo so both render identically.
class JourneyWidgetPreview extends StatefulWidget {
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
  State<JourneyWidgetPreview> createState() => _JourneyWidgetPreviewState();
}

class _JourneyWidgetPreviewState extends State<JourneyWidgetPreview> {
  Future<TripResponse?>? _trip;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void didUpdateWidget(JourneyWidgetPreview old) {
    super.didUpdateWidget(old);
    if (old.from?.id != widget.from?.id || old.to?.id != widget.to?.id) {
      _fetch();
    }
  }

  void _fetch() {
    if (widget.from != null && widget.to != null) {
      _trip = fetchTrip(widget.from!, widget.to!, widget.filter);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<TripResponse?>(
      future: _trip,
      builder: (context, snap) => MediumWidgetPreview(
        fromName: widget.fromName,
        toName: widget.toName,
        loading: snap.connectionState == ConnectionState.waiting,
        pattern:
            firstPattern(snap.data, includeFirstWalk: widget.includeFirstWalk),
      ),
    );
  }
}
