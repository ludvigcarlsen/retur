import 'package:flutter/material.dart';
import 'package:retur/models/journey.dart';
import 'package:retur/models/trip_filter.dart';
import 'package:retur/models/tripresponse.dart';
import 'package:retur/utils/trip_service.dart';

TripPattern? firstPattern(TripResponse? resp, {bool includeFirstWalk = true}) {
  final patterns = resp?.data.trip.tripPatterns ?? const [];
  if (patterns.isEmpty) return null;
  final first = patterns.first;
  return includeFirstWalk ? first : (first.withoutAccessWalk() ?? first);
}

class TripBuilder extends StatefulWidget {
  const TripBuilder({
    super.key,
    required this.from,
    required this.to,
    required this.filter,
    required this.builder,
  });

  final StopPlace? from;
  final StopPlace? to;
  final TripFilter filter;
  final AsyncWidgetBuilder<TripResponse?> builder;

  @override
  State<TripBuilder> createState() => _TripBuilderState();
}

class _TripBuilderState extends State<TripBuilder> {
  Future<TripResponse?>? _trip;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void didUpdateWidget(TripBuilder old) {
    super.didUpdateWidget(old);
    if (old.from?.id != widget.from?.id ||
        old.to?.id != widget.to?.id ||
        !old.filter.equals(widget.filter)) {
      _fetch();
    }
  }

  void _fetch() {
    if (widget.from != null && widget.to != null) {
      _trip = fetchTrip(widget.from!, widget.to!, widget.filter);
    } else {
      _trip = Future.value(null);
    }
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<TripResponse?>(future: _trip, builder: widget.builder);
}
