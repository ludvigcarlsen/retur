import 'dart:convert';

import 'package:home_widget/home_widget.dart';
import 'package:retur/models/journey.dart';
import 'package:retur/models/place.dart';
import 'package:retur/models/trip_filter.dart';
import 'package:retur/models/trip_settings.dart';

/// Owns the Flutter-side places (nodes) and journeys (edges that reference
/// places by id), and mirrors the active journey to the 'trip' key the native
/// widgets read (resolved back to embedded from/to). The widget only ever sees
/// a single active trip.
class JourneyStore {
  static const _journeysKey = 'journeys';
  static const _placesKey = 'places';
  static const _activeKey = 'activeId';
  static const _routineKey = 'routineEnabled';
  static const _defaultKey = 'defaultId';
  static const _widgetPromptKey = 'widgetPromptShown';
  static const _widgetKey = 'trip'; // read by the iOS/Android widgets

  static int _seq = 0;
  static String newId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${_seq++}';

  // --- Places -------------------------------------------------------------

  static Future<List<Place>> places() async {
    final raw = await HomeWidget.getWidgetData<String>(_placesKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => Place.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> savePlaces(List<Place> places) =>
      HomeWidget.saveWidgetData<String>(
          _placesKey, jsonEncode(places.map((p) => p.toJson()).toList()));

  static Future<Map<String, Place>> placesById() async =>
      {for (final p in await places()) p.id: p};

  /// Returns an existing place matching [stop] (same Entur id, else same
  /// coordinates), or appends a new one to [into]. Caller persists [into].
  static Place _placeFor(List<Place> into, StopPlace stop) {
    for (final p in into) {
      final sameId = stop.id != null && p.stop.id == stop.id;
      final sameCoord = p.stop.latitude == stop.latitude &&
          p.stop.longitude == stop.longitude;
      if (sameId || sameCoord) return p;
    }
    final place = Place(id: newId(), stop: stop);
    into.add(place);
    return place;
  }

  // --- Journeys -----------------------------------------------------------

  static Future<List<Journey>> load() async {
    final raw = await HomeWidget.getWidgetData<String>(_journeysKey);
    if (raw != null) {
      try {
        return (jsonDecode(raw) as List)
            .map((e) => Journey.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        // pre-Place dev data (or corrupt): ignore and fall through rather than
        // throw on open; a later save rewrites it in the current shape.
      }
    }

    // The only shipped format is the original single trip under 'trip'.
    final legacy = await HomeWidget.getWidgetData<String>(_widgetKey);
    if (legacy != null) {
      return _migrateLegacyTrip(jsonDecode(legacy) as Map<String, dynamic>);
    }

    return [];
  }

  /// Pure transform (no I/O): the shipped single-trip JSON → places + one
  /// journey. Null if the trip has no endpoints. Defaults filter/settings if
  /// absent so a real saved trip always survives.
  static ({List<Place> places, Journey journey})? journeyFromLegacyTrip(
      Map<String, dynamic> trip) {
    if (trip['from'] == null || trip['to'] == null) return null;
    final places = <Place>[];
    final from = _placeFor(places, StopPlace.fromJson(trip['from']));
    final to = _placeFor(places, StopPlace.fromJson(trip['to']));
    final journey = Journey(
      id: newId(),
      fromPlaceId: from.id,
      toPlaceId: to.id,
      filter: trip['filter'] != null
          ? TripFilter.fromJson(trip['filter'])
          : TripFilter.def(),
      settings: trip['settings'] != null
          ? TripSettings.fromJson(trip['settings'])
          : TripSettings.def(),
    );
    return (places: places, journey: journey);
  }

  static Future<List<Journey>> _migrateLegacyTrip(
      Map<String, dynamic> trip) async {
    final m = journeyFromLegacyTrip(trip);
    if (m == null) return [];
    await savePlaces(m.places);
    await save([m.journey]);
    await setActiveId(m.journey.id!);
    await setWidgetPromptShown(true); // existing user already has a trip
    await activate(m.journey);
    return [m.journey];
  }

  static Future<void> save(List<Journey> journeys) =>
      HomeWidget.saveWidgetData<String>(
          _journeysKey, jsonEncode(journeys.map((j) => j.toJson()).toList()));

  /// Creates places for the draft's endpoints (deduped) and appends a journey.
  static Future<Journey> createJourney(JourneyDraft draft) async {
    final placeList = await places();
    final from = _placeFor(placeList, draft.from!);
    final to = _placeFor(placeList, draft.to!);
    await savePlaces(placeList);

    final journeys = await load();
    final journey = Journey(
      id: newId(),
      fromPlaceId: from.id,
      toPlaceId: to.id,
      order: journeys.length,
      filter: draft.filter,
      settings: draft.settings,
    );
    journeys.add(journey);
    await save(journeys);
    return journey;
  }

  /// Updates journey [id] from [draft], reusing/creating places as needed.
  static Future<Journey?> updateJourney(String id, JourneyDraft draft) async {
    final placeList = await places();
    final from = _placeFor(placeList, draft.from!);
    final to = _placeFor(placeList, draft.to!);
    await savePlaces(placeList);

    final journeys = await load();
    final i = journeys.indexWhere((j) => j.id == id);
    if (i < 0) return null;
    journeys[i] = journeys[i].copyWith(
      fromPlaceId: from.id,
      toPlaceId: to.id,
      filter: draft.filter,
      settings: draft.settings,
    );
    await save(journeys);
    return journeys[i];
  }

  static Future<void> delete(Journey journey) async {
    final journeys = await load()
      ..removeWhere((j) => j.id == journey.id);
    await save(journeys);
  }

  static Future<String?> activeId() =>
      HomeWidget.getWidgetData<String>(_activeKey);

  static Future<void> setActiveId(String id) =>
      HomeWidget.saveWidgetData<String>(_activeKey, id);

  /// The active journey resolved to concrete endpoints (or null if none).
  static Future<JourneyDraft?> activeDraft() async {
    final journeys = await load();
    if (journeys.isEmpty) return null;
    final id = await activeId();
    final j =
        journeys.firstWhere((j) => j.id == id, orElse: () => journeys.first);
    final byId = await placesById();
    return JourneyDraft(
      id: j.id,
      from: byId[j.fromPlaceId]?.stop,
      to: byId[j.toPlaceId]?.stop,
      filter: j.filter,
      settings: j.settings,
    );
  }

  /// Marks [j] active: resolves its places to the embedded from/to the widgets
  /// read, mirrors it to the widget key, and refreshes the widget.
  static Future<void> activate(Journey j) async {
    final byId = await placesById();
    final from = byId[j.fromPlaceId]?.stop;
    final to = byId[j.toPlaceId]?.stop;
    if (from == null || to == null) return;

    await HomeWidget.saveWidgetData<String>(
        _widgetKey,
        jsonEncode({
          'from': from.toJson(),
          'to': to.toJson(),
          'filter': j.filter.toJson(),
          'settings': j.settings.toJson(),
        }));
    if (j.id != null) await setActiveId(j.id!);
    await HomeWidget.updateWidget(
        name: "TripWidgetProvider",
        iOSName: "TripWidget",
        androidName: "TripWidget");
    await HomeWidget.updateWidget(
        name: "TripBoardWidgetProvider",
        iOSName: "TripBoardWidget",
        androidName: "TripBoardWidget");
  }

  static Future<bool> routineEnabled() async =>
      (await HomeWidget.getWidgetData<bool>(_routineKey)) ?? false;

  static Future<void> setRoutineEnabled(bool value) =>
      HomeWidget.saveWidgetData<bool>(_routineKey, value);

  static Future<String?> defaultId() =>
      HomeWidget.getWidgetData<String>(_defaultKey);

  static Future<void> setDefaultId(String id) =>
      HomeWidget.saveWidgetData<String>(_defaultKey, id);

  static Future<bool> widgetPromptShown() async =>
      (await HomeWidget.getWidgetData<bool>(_widgetPromptKey)) ?? false;

  static Future<void> setWidgetPromptShown(bool value) =>
      HomeWidget.saveWidgetData<bool>(_widgetPromptKey, value);
}
