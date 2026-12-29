import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:retur/models/journey.dart';
import 'package:retur/models/place.dart';
import 'package:retur/models/trip_filter.dart';
import 'package:retur/models/trip_settings.dart';
import 'package:retur/utils/widget_pin.dart';

/// Owns the Flutter-side places (nodes) and journeys (edges that reference
/// places by id), and mirrors the active journey to the 'trip' key the native
/// widgets read (resolved back to embedded from/to). The widget only ever sees
/// a single active trip.
class JourneyStore {
  static const _journeysKey = 'journeys';
  static const _placesKey = 'places';
  static const _activeKey = 'activeId';
  static const _routineKey = 'routineEnabled';
  static const _routinePromoKey = 'routinePromoSeen';
  static const _homeKey = 'homePlaceId';
  static const _workKey = 'workPlaceId';
  static const _defaultKey = 'defaultId';
  static const _widgetPromptKey = 'widgetPromptShown';
  static const _widgetKey = 'trip'; // read by the iOS/Android widgets

  static int _seq = 0;
  static String newId() => '${DateTime.now().microsecondsSinceEpoch}-${_seq++}';

  /// Bumped after any places/journeys/active change so live screens reload.
  static final ValueNotifier<int> revision = ValueNotifier(0);

  // --- Places -------------------------------------------------------------

  static Future<List<Place>> places() async {
    final raw = await HomeWidget.getWidgetData<String>(_placesKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => Place.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> savePlaces(List<Place> places) async {
    await HomeWidget.saveWidgetData<String>(
        _placesKey, jsonEncode(places.map((p) => p.toJson()).toList()));
    revision.value++;
  }

  static Future<Map<String, Place>> placesById() async =>
      {for (final p in await places()) p.id: p};

  static bool _matches(Place p, StopPlace stop) => p.stop.id == stop.id;

  /// Returns the place with the same Entur id as [stop], refreshing its stop
  /// data (name/category) while keeping the id + label, or appends a new one.
  /// Caller persists [into].
  static Place _placeFor(List<Place> into, StopPlace stop) {
    final i = into.indexWhere((p) => _matches(p, stop));
    if (i >= 0) {
      into[i] = Place(id: into[i].id, label: into[i].label, stop: stop);
      return into[i];
    }
    final place = Place(id: newId(), stop: stop);
    into.add(place);
    return place;
  }

  /// Sets the [label] for place [id] (null clears it, reverting to the stop
  /// name).
  static Future<void> updatePlace(String id, {String? label}) async {
    final list = await places();
    final i = list.indexWhere((p) => p.id == id);
    if (i < 0) return;
    list[i] = Place(id: list[i].id, label: label, stop: list[i].stop);
    await savePlaces(list);
    await _refreshWidgetIfActive(id);
  }

  /// Re-pushes the widget snapshot if [placeId] is an endpoint of the active
  /// journey, so a label change shows up without re-selecting the journey.
  static Future<void> _refreshWidgetIfActive(String placeId) async {
    final journeys = await load();
    if (journeys.isEmpty) return;
    final id = await activeId();
    final active =
        journeys.firstWhere((j) => j.id == id, orElse: () => journeys.first);
    if (active.fromPlaceId == placeId || active.toPlaceId == placeId) {
      await activate(active);
    }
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

  static Future<void> save(List<Journey> journeys) async {
    await HomeWidget.saveWidgetData<String>(
        _journeysKey, jsonEncode(journeys.map((j) => j.toJson()).toList()));
    revision.value++;
  }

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
    await _pruneOrphanPlaces();
    return journeys[i];
  }

  static Future<void> delete(Journey journey) async {
    final wasActive = (await activeId()) == journey.id;
    final journeys = await load()
      ..removeWhere((j) => j.id == journey.id);
    await save(journeys);
    await _pruneOrphanPlaces();
    if (journeys.isEmpty) {
      // Nothing left to show; drop the widget's trip so it doesn't keep
      // rendering the deleted journey's departures.
      await _clearWidget();
    } else if (wasActive) {
      await activate(journeys.first);
    }
  }

  /// Clears the mirrored trip + active pointer and refreshes the widgets, so a
  /// placed widget falls back to its empty state instead of stale departures.
  static Future<void> _clearWidget() async {
    await HomeWidget.saveWidgetData<String>(_widgetKey, null);
    await HomeWidget.saveWidgetData<String>(_activeKey, null);
    if (Platform.isAndroid) {
      await WidgetPin.refresh();
    } else {
      await _reloadWidgets();
    }
  }

  static Future<Set<String>> usedPlaceIds() async {
    final journeys = await load();
    return {
      for (final j in journeys) ...[j.fromPlaceId, j.toPlaceId]
    };
  }

  static Future<void> deletePlace(String id) async {
    if (await homePlaceId() == id) await clearTag(PlaceKind.home);
    if (await workPlaceId() == id) await clearTag(PlaceKind.work);
    final list = await places()
      ..removeWhere((p) => p.id == id);
    await savePlaces(list);
  }

  static Future<void> editPlace(String id,
      {String? label, PlaceKind? kind}) async {
    await updatePlace(id, label: label);
    if (await homePlaceId() == id && kind != PlaceKind.home) {
      await _moveTag(PlaceKind.home, null);
    }
    if (await workPlaceId() == id && kind != PlaceKind.work) {
      await _moveTag(PlaceKind.work, null);
    }
    if (kind != null) await _moveTag(kind, id);
    await _pruneOrphanPlaces();
  }

  static Future<void> _pruneOrphanPlaces() async {
    final used = await usedPlaceIds();
    final home = await homePlaceId();
    final work = await workPlaceId();
    final list = await places();
    final kept = list
        .where((p) =>
            p.label != null ||
            used.contains(p.id) ||
            p.id == home ||
            p.id == work)
        .toList();
    if (kept.length != list.length) await savePlaces(kept);
  }

  static Future<String?> activeId() =>
      HomeWidget.getWidgetData<String>(_activeKey);

  static Future<void> setActiveId(String id) async {
    await HomeWidget.saveWidgetData<String>(_activeKey, id);
    revision.value++;
  }

  /// Stop JSON for the widget, with [Place.displayName] as the name so the
  /// native header can show the favorite label ("Home"). Routing is unaffected:
  /// Entur resolves the trip from the place id + coordinates and treats name as
  /// pass-through.
  static Map<String, dynamic> _widgetStop(Place p) =>
      p.stop.toJson()..['name'] = p.displayName;

  static Future<Journey?> byId(String id) async {
    for (final j in await load()) {
      if (j.id == id) return j;
    }
    return null;
  }

  /// Journey [id] resolved to concrete endpoints for the editor (null if gone).
  static Future<JourneyDraft?> draftById(String id) async {
    final j = await byId(id);
    if (j == null) return null;
    final byIdMap = await placesById();
    return JourneyDraft(
      id: j.id,
      from: byIdMap[j.fromPlaceId]?.stop,
      to: byIdMap[j.toPlaceId]?.stop,
      filter: j.filter,
      settings: j.settings,
    );
  }

  static Future<void> activateById(String id) async {
    final j = await byId(id);
    if (j != null) await activate(j);
  }

  /// Activates [j] only when no live journey is active, so the first journey
  /// added claims the widget while later ones are promoted manually.
  static Future<void> activateIfNone(Journey j) async {
    final id = await activeId();
    final hasActive = id != null && await byId(id) != null;
    if (!hasActive) await activate(j);
  }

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
  /// read, mirrors it to the widget key, and refreshes the widget. Called from
  /// the foreground (UI), so it uses the reliable runComposition push.
  static Future<void> activate(Journey j) async {
    final byId = await placesById();
    final from = byId[j.fromPlaceId];
    final to = byId[j.toPlaceId];
    if (from == null || to == null) return;

    await _writeTrip(from, to, j.filter, j.settings);
    if (j.id != null) await setActiveId(j.id!);
    // Android: Glance's update path drops these for placed widgets, so push
    // RemoteViews directly (needs the foreground MethodChannel).
    if (Platform.isAndroid) {
      await WidgetPin.refresh();
    } else {
      await _reloadWidgets();
    }
  }

  /// Activates [journey] with the origin at [originPlaceId] (direction outbound
  /// from the entered geofence anchor). Refreshes widgets via `updateWidget`,
  /// which works from a background isolate (the routine geofence callback runs
  /// there, with no MethodChannel/Activity available for [WidgetPin.refresh]).
  static Future<void> activateFromAnchor(
      Journey journey, String originPlaceId) async {
    final byId = await placesById();
    final outbound = originPlaceId == journey.fromPlaceId;
    final from = byId[outbound ? journey.fromPlaceId : journey.toPlaceId];
    final to = byId[outbound ? journey.toPlaceId : journey.fromPlaceId];
    if (from == null || to == null) return;

    await _writeTrip(from, to, journey.filter, journey.settings);
    if (journey.id != null) await setActiveId(journey.id!);
    await _reloadWidgets();
  }

  /// Way-home from a bare coordinate (no Entur stop) to home, all-modes
  /// defaults. No-op if no home is set. Background-safe.
  static Future<void> wayHomeFromCoords(
      double latitude, double longitude) async {
    final home = await homePlace();
    if (home == null) return;
    final origin = {
      'id': '',
      'name': 'Current location',
      'latitude': latitude,
      'longitude': longitude,
      'category': <String>[],
    };
    await _writeTripJson(
        origin, _widgetStop(home), TripFilter.def(), TripSettings.def());
    await _reloadWidgets();
  }

  /// Reloads both widget kinds via `updateWidget`. Works from a background
  /// isolate (unlike [WidgetPin.refresh], which needs the foreground Activity).
  static Future<void> _reloadWidgets() async {
    await HomeWidget.updateWidget(
        name: "TripWidgetProvider",
        iOSName: "TripWidget",
        androidName: "TripWidget");
    await HomeWidget.updateWidget(
        name: "TripBoardWidgetProvider",
        iOSName: "TripBoardWidget",
        androidName: "TripBoardWidget");
  }

  static Future<void> _writeTrip(
          Place from, Place to, TripFilter filter, TripSettings settings) =>
      _writeTripJson(_widgetStop(from), _widgetStop(to), filter, settings);

  static Future<void> _writeTripJson(Map<String, dynamic> from,
      Map<String, dynamic> to, TripFilter filter, TripSettings settings) async {
    await HomeWidget.saveWidgetData<String>(
        _widgetKey,
        jsonEncode({
          'from': from,
          'to': to,
          'filter': filter.toJson(),
          'settings': settings.toJson(),
        }));
  }

  static Future<bool> routineEnabled() async =>
      (await HomeWidget.getWidgetData<bool>(_routineKey)) ?? false;

  static Future<void> setRoutineEnabled(bool value) async {
    await HomeWidget.saveWidgetData<bool>(_routineKey, value);
    revision.value++;
  }

  static Future<bool> routinePromoSeen() async =>
      (await HomeWidget.getWidgetData<bool>(_routinePromoKey)) ?? false;

  static Future<void> setRoutinePromoSeen(bool value) =>
      HomeWidget.saveWidgetData<bool>(_routinePromoKey, value);

  static String _tagKey(PlaceKind kind) =>
      kind == PlaceKind.home ? _homeKey : _workKey;

  static Future<String?> _tagId(String key) async {
    final id = await HomeWidget.getWidgetData<String>(key);
    return (id == null || id.isEmpty) ? null : id;
  }

  static Future<String?> homePlaceId() => _tagId(_homeKey);

  static Future<String?> workPlaceId() => _tagId(_workKey);

  static Future<Place?> homePlace() async {
    final id = await homePlaceId();
    return id == null ? null : (await placesById())[id];
  }

  static Future<Map<String, PlaceKind>> placeKinds() async {
    final home = await homePlaceId();
    final work = await workPlaceId();
    return {
      if (home != null) home: PlaceKind.home,
      if (work != null) work: PlaceKind.work,
    };
  }

  static Future<void> _moveTag(PlaceKind kind, String? id) async {
    final key = _tagKey(kind);
    final prev = await _tagId(key);
    if (prev != null &&
        prev != id &&
        (await placesById())[prev]?.label == kind.label) {
      await updatePlace(prev, label: null);
    }
    await HomeWidget.saveWidgetData<String>(key, id ?? '');
    revision.value++;
  }

  static Future<void> setTag(PlaceKind kind, String id) async {
    if (((await placesById())[id]?.label ?? '').isEmpty) {
      await updatePlace(id, label: kind.label);
    }
    await _moveTag(kind, id);
  }

  static Future<void> clearTag(PlaceKind kind) => _moveTag(kind, null);

  static Future<void> setHomePlaceId(String id) => setTag(PlaceKind.home, id);

  static Future<void> setHome(StopPlace stop) async {
    final list = await places();
    final place = _placeFor(list, stop);
    await savePlaces(list);
    await setTag(PlaceKind.home, place.id);
  }

  static Future<void> clearHome() => clearTag(PlaceKind.home);

  /// The place most journeys start from — a sensible Home suggestion.
  static Future<Place?> suggestedHome() async {
    final journeys = await load();
    if (journeys.isEmpty) return null;
    final counts = <String, int>{};
    for (final j in journeys) {
      counts[j.fromPlaceId] = (counts[j.fromPlaceId] ?? 0) + 1;
    }
    final best =
        counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
    return (await placesById())[best];
  }

  static Future<String?> defaultId() =>
      HomeWidget.getWidgetData<String>(_defaultKey);

  static Future<void> setDefaultId(String id) =>
      HomeWidget.saveWidgetData<String>(_defaultKey, id);

  static Future<bool> widgetPromptShown() async =>
      (await HomeWidget.getWidgetData<bool>(_widgetPromptKey)) ?? false;

  static Future<void> setWidgetPromptShown(bool value) =>
      HomeWidget.saveWidgetData<bool>(_widgetPromptKey, value);
}
