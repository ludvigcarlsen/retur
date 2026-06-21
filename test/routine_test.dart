import 'package:flutter_test/flutter_test.dart';
import 'package:retur/models/journey.dart';
import 'package:retur/models/place.dart';
import 'package:retur/utils/routine.dart';

Place place(String id, double lat, double lng) =>
    Place(id: id, stop: StopPlace(id, id, lat, lng));

Journey journey(String id, String from, String to, {int order = 0}) =>
    Journey(id: id, fromPlaceId: from, toPlaceId: to, order: order);

void main() {
  group('savedPlaceContaining', () {
    final a = place('a', 59.9000, 10.7500);
    final b = place('b', 59.9020, 10.7500); // ~222m north of a

    test('returns the place whose radius contains the point', () {
      final here = savedPlaceContaining(59.9008, 10.7500, [a, b], 300);
      expect(here?.id, 'a');
    });

    test('returns null when no place is within radius', () {
      expect(savedPlaceContaining(59.9100, 10.7500, [a, b], 300), isNull);
    });

    test('returns the nearest when several contain the point', () {
      // ~89m from a, ~133m from b — both within 300m, a is closer.
      final here = savedPlaceContaining(59.9008, 10.7500, [a, b], 300);
      expect(here?.id, 'a');
    });
  });

  group('journeyForAnchor', () {
    final j1 = journey('j1', 'home', 'work', order: 0);
    final j2 = journey('j2', 'home', 'gym', order: 1);
    final journeys = [j1, j2];

    test('prefers the active journey when it is anchored here', () {
      expect(journeyForAnchor(journeys, 'home', 'j2')?.id, 'j2');
    });

    test('falls back to first by order when the active is not anchored here',
        () {
      expect(journeyForAnchor(journeys, 'home', 'jX')?.id, 'j1');
      expect(journeyForAnchor(journeys, 'home', null)?.id, 'j1');
    });

    test('matches either endpoint, direction-agnostic', () {
      expect(journeyForAnchor(journeys, 'work', null)?.id, 'j1');
    });

    test('returns null when nothing anchors here', () {
      expect(journeyForAnchor(journeys, 'beach', 'j1'), isNull);
    });
  });
}
