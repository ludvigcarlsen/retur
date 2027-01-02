import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:retur/models/journey.dart';
import 'package:retur/models/trip_filter.dart';
import 'package:retur/models/trip_settings.dart';
import 'package:retur/utils/transportmodes.dart';

class ResolvedTrip {
  final StopPlace from;
  final StopPlace to;
  final TripFilter filter;
  final TripSettings settings;
  final String? journeyId;

  const ResolvedTrip({
    required this.from,
    required this.to,
    required this.filter,
    required this.settings,
    this.journeyId,
  });

  bool get wayHome => from.id.isEmpty;
}

class RoutineResolver {
  static const _channel =
      MethodChannel('io.github.ludvigcarlsen.retur/widgets');

  static Future<ResolvedTrip?> resolve() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 5),
        ),
      );
      final json = await _channel.invokeMethod<String>('resolveRoutine', {
        'latitude': position.latitude,
        'longitude': position.longitude,
      });
      if (json == null) return null;
      return _parse(jsonDecode(json) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static ResolvedTrip _parse(Map<String, dynamic> trip) => ResolvedTrip(
        from: _stop(trip['from'] as Map<String, dynamic>),
        to: _stop(trip['to'] as Map<String, dynamic>),
        filter: _filter(trip['filter'] as Map<String, dynamic>?),
        settings:
            TripSettings((trip['settings']?['includeFirstWalk'] as bool?) ?? true),
        journeyId: trip['journeyId'] as String?,
      );

  static StopPlace _stop(Map<String, dynamic> json) => StopPlace(
        (json['id'] ?? '') as String,
        (json['name'] ?? '') as String,
        (json['latitude'] as num).toDouble(),
        (json['longitude'] as num).toDouble(),
        (json['category'] as List?)?.cast<String>() ?? const [],
      );

  static TripFilter _filter(Map<String, dynamic>? json) {
    if (json == null) return TripFilter.def();
    final modes = ((json['not']?['transportModes'] as List?) ?? const [])
        .map<TransportMode>((e) => TransportMode.fromJson(e))
        .toSet();
    return TripFilter(
      ExcludeModes(modes),
      (json['walkSpeed'] as num?)?.toDouble() ?? TripFilter.defaultWalkSpeed,
    );
  }
}
