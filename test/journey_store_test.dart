import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:retur/models/journey.dart';
import 'package:retur/models/place.dart';
import 'package:retur/models/trip_filter.dart';
import 'package:retur/models/trip_settings.dart';
import 'package:retur/utils/journey_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // In-memory stand-in for the home_widget native store.
  final store = <String, Object?>{};

  setUp(() {
    store.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('home_widget'),
            (call) async {
      switch (call.method) {
        case 'saveWidgetData':
          store[call.arguments['id'] as String] = call.arguments['data'];
          return true;
        case 'getWidgetData':
          return store[call.arguments['id']] ?? call.arguments['defaultValue'];
        default:
          return null; // updateWidget, setAppGroupId, …
      }
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('home_widget'), null);
  });

  // Distinct coords per id so coordinate-dedup doesn't merge different stops.
  StopPlace stop(String id) {
    final n = id.codeUnitAt(0).toDouble();
    return StopPlace(id, id, 59 + n / 100, 10 + n / 100);
  }

  JourneyDraft draft(StopPlace from, StopPlace to) => JourneyDraft(
      from: from,
      to: to,
      filter: TripFilter.def(),
      settings: TripSettings.def());

  Future<Place> placeForStop(String id) async =>
      (await JourneyStore.places()).firstWhere((p) => p.stop.id == id);

  test('createJourney creates two places and one journey', () async {
    final j = await JourneyStore.createJourney(draft(stop('A'), stop('B')));

    expect((await JourneyStore.places()).length, 2);
    expect((await JourneyStore.load()).length, 1);
    expect(j.fromPlaceId, isNot(j.toPlaceId));
  });

  test('identical endpoints dedup to a single place', () async {
    final s = stop('A');
    final j = await JourneyStore.createJourney(draft(s, s));

    expect((await JourneyStore.places()).length, 1);
    expect(j.fromPlaceId, j.toPlaceId);
  });

  test('a stop shared across journeys is one place', () async {
    await JourneyStore.createJourney(draft(stop('A'), stop('B')));
    await JourneyStore.createJourney(draft(stop('A'), stop('C')));

    expect((await JourneyStore.places()).length, 3); // A reused
  });

  test('editing a journey repoints it and prunes the old unlabelled place',
      () async {
    final j = await JourneyStore.createJourney(draft(stop('A'), stop('B')));
    await JourneyStore.updateJourney(j.id!, draft(stop('D'), stop('B')));

    final ids = (await JourneyStore.places()).map((p) => p.stop.id).toSet();
    expect(ids, {'D', 'B'}); // A gone (unlabelled, unused)
  });

  test('repointing to an existing stop reuses that place', () async {
    final j1 = await JourneyStore.createJourney(draft(stop('A'), stop('B')));
    await JourneyStore.createJourney(draft(stop('C'), stop('B')));
    final cId = (await placeForStop('C')).id;

    await JourneyStore.updateJourney(j1.id!, draft(stop('C'), stop('B')));

    final j1after = (await JourneyStore.load()).firstWhere((x) => x.id == j1.id);
    expect(j1after.fromPlaceId, cId);
  });

  test('editing away from a labelled place keeps it as an orphan favorite',
      () async {
    final j = await JourneyStore.createJourney(draft(stop('A'), stop('B')));
    await JourneyStore.updatePlace((await placeForStop('A')).id, label: 'Home');

    await JourneyStore.updateJourney(j.id!, draft(stop('D'), stop('B')));

    final places = await JourneyStore.places();
    expect(places.where((p) => p.label == 'Home').length, 1); // kept
    expect(places.map((p) => p.stop.id).toSet(), {'A', 'D', 'B'});
  });

  test('updatePlace sets then clears the label', () async {
    await JourneyStore.createJourney(draft(stop('A'), stop('B')));
    final id = (await placeForStop('A')).id;

    await JourneyStore.updatePlace(id, label: 'Home');
    expect((await placeForStop('A')).label, 'Home');

    await JourneyStore.updatePlace(id, label: null);
    expect((await placeForStop('A')).label, isNull);
  });

  test('usedPlaceIds reflects the journeys; deletePlace removes a place',
      () async {
    final j = await JourneyStore.createJourney(draft(stop('A'), stop('B')));
    expect(await JourneyStore.usedPlaceIds(), {j.fromPlaceId, j.toPlaceId});

    await JourneyStore.deletePlace(j.fromPlaceId);
    expect((await JourneyStore.places()).any((p) => p.id == j.fromPlaceId),
        isFalse);
  });

  test('activate mirrors the resolved from/to to the widget trip key',
      () async {
    final j = await JourneyStore.createJourney(draft(stop('A'), stop('B')));
    await JourneyStore.activate(j);

    final trip = jsonDecode(store['trip'] as String);
    expect(trip['from']['id'], 'A');
    expect(trip['to']['id'], 'B');
    expect(await JourneyStore.activeId(), j.id);
  });

  test('activate writes the place label into the widget from/to name',
      () async {
    final j = await JourneyStore.createJourney(draft(stop('A'), stop('B')));
    await JourneyStore.updatePlace((await placeForStop('A')).id, label: 'Home');
    await JourneyStore.activate(j);

    final trip = jsonDecode(store['trip'] as String);
    expect(trip['from']['name'], 'Home'); // labelled → favorite label
    expect(trip['to']['name'], 'B'); // unlabelled → stop name
    expect(trip['from']['id'], 'A'); // id preserved for routing
  });

  test('labelling an active journey place re-pushes the widget snapshot',
      () async {
    final j = await JourneyStore.createJourney(draft(stop('A'), stop('B')));
    await JourneyStore.activate(j);
    await JourneyStore.updatePlace((await placeForStop('A')).id, label: 'Home');

    final trip = jsonDecode(store['trip'] as String);
    expect(trip['from']['name'], 'Home');
  });

  test('activateFromAnchor flips direction based on the entered anchor',
      () async {
    final j = await JourneyStore.createJourney(draft(stop('A'), stop('B')));

    // entering the destination anchor → outbound from there (reversed)
    await JourneyStore.activateFromAnchor(j, j.toPlaceId);
    var trip = jsonDecode(store['trip'] as String);
    expect(trip['from']['id'], 'B');
    expect(trip['to']['id'], 'A');

    // entering the origin anchor → forward
    await JourneyStore.activateFromAnchor(j, j.fromPlaceId);
    trip = jsonDecode(store['trip'] as String);
    expect(trip['from']['id'], 'A');
    expect(trip['to']['id'], 'B');
  });

  test('setHome reuses an existing place and homePlace resolves it', () async {
    await JourneyStore.createJourney(draft(stop('A'), stop('B')));
    final placesBefore = (await JourneyStore.places()).length;

    await JourneyStore.setHome(stop('A')); // same stop as journey origin
    expect((await JourneyStore.places()).length, placesBefore); // no new place
    expect((await JourneyStore.homePlace())?.stop.id, 'A');
  });

  test('setHome creates a place for an unused stop', () async {
    await JourneyStore.createJourney(draft(stop('A'), stop('B')));

    await JourneyStore.setHome(stop('C'));
    expect((await JourneyStore.homePlace())?.stop.id, 'C');
    expect((await JourneyStore.places()).any((p) => p.stop.id == 'C'), isTrue);
  });

  test('clearHome unsets home and removes the default label', () async {
    await JourneyStore.createJourney(draft(stop('A'), stop('B')));
    await JourneyStore.setHome(stop('A'));
    await JourneyStore.clearHome();
    expect(await JourneyStore.homePlace(), isNull);
    expect(await JourneyStore.homePlaceId(), isNull);
    expect((await placeForStop('A')).label, isNull); // default "Home" cleared
  });

  test('suggestedHome picks the most common journey origin', () async {
    await JourneyStore.createJourney(draft(stop('A'), stop('B')));
    await JourneyStore.createJourney(draft(stop('A'), stop('C')));
    await JourneyStore.createJourney(draft(stop('D'), stop('B')));

    expect((await JourneyStore.suggestedHome())?.stop.id, 'A');
  });

  test('setHome gives an unlabelled home the default label "Home"', () async {
    await JourneyStore.createJourney(draft(stop('A'), stop('B')));
    await JourneyStore.setHome(stop('A'));
    expect((await JourneyStore.homePlace())?.label, 'Home');
  });

  test('setHome keeps a custom label instead of the default', () async {
    await JourneyStore.createJourney(draft(stop('A'), stop('B')));
    await JourneyStore.updatePlace((await placeForStop('A')).id, label: 'Casa');
    await JourneyStore.setHome(stop('A'));
    expect((await JourneyStore.homePlace())?.label, 'Casa');
  });

  test('renaming the home label keeps it linked as home (by id)', () async {
    await JourneyStore.createJourney(draft(stop('A'), stop('B')));
    await JourneyStore.setHome(stop('A'));
    final homeId = (await JourneyStore.homePlace())!.id;

    await JourneyStore.updatePlace(homeId, label: 'Casa'); // user renames
    expect(await JourneyStore.homePlaceId(), homeId); // still linked
    expect((await JourneyStore.homePlace())?.label, 'Casa');
  });

  test('changing home moves the default "Home" label to the new place',
      () async {
    await JourneyStore.createJourney(draft(stop('A'), stop('B')));
    await JourneyStore.setHome(stop('A'));
    await JourneyStore.setHome(stop('B'));

    expect((await placeForStop('A')).label, isNull); // default cleared
    expect((await placeForStop('B')).label, 'Home');
  });

  test('home place survives journey pruning even when unlabelled', () async {
    final j = await JourneyStore.createJourney(draft(stop('A'), stop('B')));
    await JourneyStore.setHome(stop('C')); // not a journey endpoint
    await JourneyStore.updatePlace(
        (await placeForStop('C')).id, label: null); // user clears the label
    await JourneyStore.delete(j); // triggers prune

    expect((await JourneyStore.homePlace())?.stop.id, 'C'); // kept by id
  });
}
