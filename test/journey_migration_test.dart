import 'package:flutter_test/flutter_test.dart';
import 'package:retur/utils/journey_store.dart';

void main() {
  Map<String, dynamic> stop(String id, String name, double lat, double lon) =>
      {'id': id, 'name': name, 'latitude': lat, 'longitude': lon};

  test('migrates the shipped single trip to two places + one journey', () {
    final trip = {
      'from': stop('NSR:StopPlace:1', 'Alna', 59.93, 10.83),
      'to': stop('NSR:StopPlace:2', 'Jernbanetorget', 59.91, 10.75),
      'filter': {
        'not': {'transportModes': []},
        'walkSpeed': 4.8
      },
      'settings': {'includeFirstWalk': true},
    };

    final m = JourneyStore.journeyFromLegacyTrip(trip)!;

    expect(m.places.length, 2);
    expect(m.journey.fromPlaceId, m.places[0].id);
    expect(m.journey.toPlaceId, m.places[1].id);
    expect(m.places[0].stop.name, 'Alna');
    expect(m.places[1].stop.name, 'Jernbanetorget');
    expect(m.places[0].label, isNull); // user names it later
    expect(m.journey.settings.includeFirstWalk, true);
    expect(m.journey.filter.walkSpeed, 4.8);
  });

  test('dedups when both endpoints are the same stop', () {
    final same = stop('NSR:StopPlace:1', 'Alna', 59.93, 10.83);
    final m = JourneyStore.journeyFromLegacyTrip({'from': same, 'to': same})!;

    expect(m.places.length, 1);
    expect(m.journey.fromPlaceId, m.journey.toPlaceId);
  });

  test('tolerates a trip missing filter/settings (defaults applied)', () {
    final trip = {
      'from': stop('NSR:StopPlace:1', 'Alna', 59.93, 10.83),
      'to': stop('NSR:StopPlace:2', 'Sentrum', 59.91, 10.75),
    };

    final m = JourneyStore.journeyFromLegacyTrip(trip)!;

    expect(m.places.length, 2);
    expect(m.journey.settings.includeFirstWalk, true); // TripSettings.def()
  });

  test('returns null when there are no endpoints', () {
    expect(JourneyStore.journeyFromLegacyTrip({}), isNull);
  });
}
