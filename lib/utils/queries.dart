import 'dart:convert';

import 'package:retur/models/journey.dart';
import 'package:retur/models/trip_filter.dart';

class Queries {
  static String journeyPlannerV3BaseUrl =
      "https://api.entur.io/journey-planner/v3/graphql";

  static String geocoderBaseUrl = "https://api.entur.io/geocoder/v1";

  static String reverse(double latitude, double longitude) =>
      "$geocoderBaseUrl/reverse?point.lat=$latitude&point.lon=$longitude"
      "&size=10&lang=no&layers=venue";

  static Map<String, String> headers = {
    'Content-Type': 'application/json',
    'ET-Client-Name': 'ludvigcarlsen-retur'
  };

  static String trip(StopPlace from, StopPlace to, TripFilter? filter) {
    filter ??= TripFilter.def();
    final filters = filter.not.transportModes.isNotEmpty
        ? 'filters: ${filter.toQueryJson()}'
        : 'filters: {}';
    return """
      {
        trip(
          from: {
            place: ${jsonEncode(from.id)},
            coordinates: {latitude: ${from.latitude}, longitude: ${from.longitude}},
            name: ${jsonEncode(from.name)}}
          to: {
            place: ${jsonEncode(to.id)},
            coordinates: {latitude: ${to.latitude}, longitude: ${to.longitude}},
            name: ${jsonEncode(to.name)}}
          $filters
          modes: {accessMode: foot, egressMode: foot}
          walkSpeed: ${filter.walkSpeed / 3.6}
          ) {
          tripPatterns {
            expectedStartTime
            duration
            legs {
              mode
              distance
              duration
              line {
                id
                publicCode
                name
              }
              fromEstimatedCall {
                destinationDisplay {
                  frontText
                }
              }
            }
            distance
            expectedEndTime
            endTime
            startTime
          }
        }
      }"""
        .trim();
  }
}
