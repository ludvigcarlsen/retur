import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:retur/models/journey.dart';
import 'package:retur/models/trip_filter.dart';
import 'package:retur/models/tripresponse.dart';
import 'package:retur/utils/network_failure.dart';
import 'package:retur/utils/queries.dart';

Future<TripResponse> fetchTrip(
    StopPlace from, StopPlace to, TripFilter filter) {
  return guardNetwork(() async {
    final response = await http.post(
      Uri.parse(Queries.journeyPlannerV3BaseUrl),
      headers: Queries.headers,
      body: json.encode({'query': Queries.trip(from, to, filter)}),
    );
    return TripResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
  });
}
