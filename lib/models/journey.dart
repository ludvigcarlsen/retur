import 'package:retur/models/searchresponse.dart';
import 'package:retur/models/trip_settings.dart';

import 'trip_filter.dart';

class Journey {
  final String? id;
  final String fromPlaceId;
  final String toPlaceId;
  late TripSettings settings;
  late TripFilter filter;

  Journey({
    this.id,
    required this.fromPlaceId,
    required this.toPlaceId,
    TripFilter? filter,
    TripSettings? settings,
  }) {
    this.filter = filter ?? TripFilter.def();
    this.settings = settings ?? TripSettings.def();
  }

  Journey copyWith({
    String? fromPlaceId,
    String? toPlaceId,
    TripFilter? filter,
    TripSettings? settings,
  }) =>
      Journey(
        id: id,
        fromPlaceId: fromPlaceId ?? this.fromPlaceId,
        toPlaceId: toPlaceId ?? this.toPlaceId,
        filter: filter ?? this.filter,
        settings: settings ?? this.settings,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'fromPlaceId': fromPlaceId,
        'toPlaceId': toPlaceId,
        'filter': filter.toJson(),
        'settings': settings.toJson()
      };

  factory Journey.fromJson(Map<String, dynamic> json) => Journey(
        id: json['id'] as String?,
        fromPlaceId: json['fromPlaceId'] as String,
        toPlaceId: json['toPlaceId'] as String,
        filter: TripFilter.fromJson(json['filter']),
        settings: TripSettings.fromJson(json['settings']),
      );
}

class JourneyDraft {
  final String? id;
  final StopPlace? from;
  final StopPlace? to;
  final TripFilter filter;
  final TripSettings settings;

  JourneyDraft({
    this.id,
    this.from,
    this.to,
    TripFilter? filter,
    TripSettings? settings,
  })  : filter = filter ?? TripFilter.def(),
        settings = settings ?? TripSettings.def();
}

class StopPlace {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final List<String> category;

  StopPlace(this.id, this.name, this.latitude, this.longitude,
      [this.category = const []]);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'latitude': latitude,
        'longitude': longitude,
        'category': category,
      };

  factory StopPlace.fromJson(Map<String, dynamic> json) {
    return StopPlace(
      json['id'] as String,
      json['name'] as String,
      json['latitude'] as double,
      json['longitude'] as double,
      (json['category'] as List?)?.cast<String>() ?? const [],
    );
  }

  factory StopPlace.fromFeature(Feature feature) {
    return StopPlace(
      feature.properties.id,
      feature.properties.name,
      feature.geometry.coordinates[1],
      feature.geometry.coordinates[0],
      feature.properties.category,
    );
  }
}
