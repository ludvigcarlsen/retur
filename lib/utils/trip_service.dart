import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:retur/models/journey.dart';
import 'package:retur/models/trip_filter.dart';
import 'package:retur/models/tripresponse.dart';
import 'package:retur/utils/queries.dart';

/// Null signals an unreachable/failed lookup (network down, bad body) so the UI
/// can distinguish "couldn't load" from a loaded-but-empty result. A well-formed
/// error payload still parses to an empty [TripResponse] via its tolerant model.
Future<TripResponse?> fetchTrip(
    StopPlace from, StopPlace to, TripFilter filter) async {
  try {
    final response = await http.post(
      Uri.parse(Queries.journeyPlannerV3BaseUrl),
      headers: Queries.headers,
      body: json.encode({'query': Queries.trip(from, to, filter)}),
    );
    return TripResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
  } catch (_) {
    return null;
  }
}
