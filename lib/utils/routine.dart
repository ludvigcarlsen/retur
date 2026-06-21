import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:home_widget/home_widget.dart';
import 'package:native_geofence/native_geofence.dart';
import 'package:retur/models/journey.dart';
import 'package:retur/models/place.dart';
import 'package:retur/utils/journey_store.dart';

const _appGroup = 'group.returwidget';
const _radiusMeters = 300.0;
const _roamingId = '__roaming__';
// iOS caps monitored regions at 20; reserve one for the roaming geofence.
const _maxSavedGeofences = 19;

/// Nearest used place whose [radiusMeters] circle contains the point, or null.
Place? savedPlaceContaining(double latitude, double longitude,
    List<Place> places, double radiusMeters) {
  Place? best;
  var bestDistance = radiusMeters;
  for (final p in places) {
    final d =
        _distanceMeters(latitude, longitude, p.stop.latitude, p.stop.longitude);
    if (d <= bestDistance) {
      bestDistance = d;
      best = p;
    }
  }
  return best;
}

/// The journey to show when standing at [placeId]: the active one if it's
/// anchored there, otherwise the first by `order`. Null if nothing anchors here.
Journey? journeyForAnchor(
    List<Journey> journeys, String placeId, String? activeId) {
  final anchored = journeys
      .where((j) => j.fromPlaceId == placeId || j.toPlaceId == placeId)
      .toList();
  if (anchored.isEmpty) return null;
  for (final j in anchored) {
    if (j.id == activeId) return j;
  }
  anchored.sort((a, b) => a.order.compareTo(b.order));
  return anchored.first;
}

double _distanceMeters(double lat1, double lon1, double lat2, double lon2) {
  const earth = 6371000.0;
  final dLat = _radians(lat2 - lat1);
  final dLon = _radians(lon2 - lon1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_radians(lat1)) *
          math.cos(_radians(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  return earth * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

double _radians(double degrees) => degrees * math.pi / 180;

/// Geofence handler. Runs in a background isolate — the app may be killed.
@pragma('vm:entry-point')
Future<void> routineGeofenceCallback(GeofenceCallbackParams params) async {
  // The background isolate needs the app group set before touching widget data.
  await HomeWidget.setAppGroupId(_appGroup);
  await Routine.resolve(
      latitude: params.location?.latitude,
      longitude: params.location?.longitude);
}

/// Home-centric way-home engine. At a saved place we show that place's journey
/// (direction set by which end we're at); anywhere else we show the way home
/// from the current location, with a roaming geofence to catch the next move.
class Routine {
  static final _mgr = NativeGeofenceManager.instance;
  static String? _lastSignature;

  static Future<void> sync() async {
    await _mgr.initialize();
    await _mgr.removeAllGeofences();
    if (!await JourneyStore.routineEnabled()) return;

    final byId = await JourneyStore.placesById();
    final used = await JourneyStore.usedPlaceIds();
    var places = [for (final id in used) byId[id]].whereType<Place>().toList();
    if (places.length > _maxSavedGeofences) {
      debugPrint('Routine: ${places.length} saved places exceed the iOS cap; '
          'monitoring the first $_maxSavedGeofences');
      places = places.sublist(0, _maxSavedGeofences);
    }

    for (final place in places) {
      try {
        await _mgr.createGeofence(
          Geofence(
            id: place.id,
            location: Location(
                latitude: place.stop.latitude, longitude: place.stop.longitude),
            radiusMeters: _radiusMeters,
            triggers: {GeofenceEvent.enter, GeofenceEvent.exit},
            iosSettings: const IosGeofenceSettings(initialTrigger: true),
            androidSettings: const AndroidGeofenceSettings(
                initialTriggers: {GeofenceEvent.enter}),
          ),
          routineGeofenceCallback,
        );
      } catch (e) {
        // e.g. Android requires background location to register a geofence;
        // tolerate it — they register once "Allow all the time" is granted.
        debugPrint('Routine: geofence ${place.id} not registered: $e');
      }
    }

    // Set the initial widget state from where we are right now.
    await resolve();
  }

  /// Resolve the widget to the current location: a saved place's journey if
  /// we're at one, otherwise the way home. Reads a fresh GPS fix when the
  /// trigger didn't supply one (iOS exit events, and the foreground bootstrap).
  static Future<void> resolve({double? latitude, double? longitude}) async {
    if (!await JourneyStore.routineEnabled()) return;
    await _mgr.initialize();

    double lat, lng;
    if (latitude != null && longitude != null) {
      lat = latitude;
      lng = longitude;
    } else {
      try {
        final pos = await Geolocator.getCurrentPosition();
        lat = pos.latitude;
        lng = pos.longitude;
      } catch (e) {
        debugPrint('Routine: no location fix: $e');
        return;
      }
    }

    final byId = await JourneyStore.placesById();
    final used = await JourneyStore.usedPlaceIds();
    final candidates =
        [for (final id in used) byId[id]].whereType<Place>().toList();
    final here = savedPlaceContaining(lat, lng, candidates, _radiusMeters);

    if (here != null) {
      final journey = journeyForAnchor(
          await JourneyStore.load(), here.id, await JourneyStore.activeId());
      if (journey != null) {
        await JourneyStore.activateFromAnchor(journey, here.id);
      }
      await _removeRoaming();
      return;
    }

    // At home but home isn't a journey endpoint → way-home would be home→home.
    // Suppress it for now (leaves the widget as-is). See memory
    // routine-home-not-journey-endpoint — this needs a real fix.
    final home = await JourneyStore.homePlace();
    if (home != null &&
        _distanceMeters(lat, lng, home.stop.latitude, home.stop.longitude) <=
            _radiusMeters) {
      return;
    }

    await JourneyStore.wayHomeFromCoords(lat, lng);
    await _registerRoaming(lat, lng);
  }

  static Future<void> _registerRoaming(
      double latitude, double longitude) async {
    try {
      // Same id overwrites, so this also re-centers an existing roaming fence.
      await _mgr.createGeofence(
        Geofence(
          id: _roamingId,
          location: Location(latitude: latitude, longitude: longitude),
          radiusMeters: _radiusMeters,
          triggers: {GeofenceEvent.exit},
          iosSettings: const IosGeofenceSettings(initialTrigger: false),
          androidSettings: const AndroidGeofenceSettings(initialTriggers: {}),
        ),
        routineGeofenceCallback,
      );
    } catch (e) {
      debugPrint('Routine: roaming geofence not registered: $e');
    }
  }

  static Future<void> _removeRoaming() async {
    try {
      await _mgr.removeGeofenceById(_roamingId);
    } catch (e) {
      debugPrint('Routine: roaming geofence not removed: $e');
    }
  }

  static Future<void> disable() async {
    await JourneyStore.setRoutineEnabled(false);
    await _mgr.initialize();
    await _mgr.removeAllGeofences();
  }

  // Foreground only — the geofence callback runs in its own isolate and never
  // calls this.
  static void startWatching() {
    JourneyStore.revision.addListener(_maybeSync);
    _maybeSync();
  }

  // Re-register only when the geofence-relevant data actually changes (home or
  // a used place's coords), not on every active-journey switch, to avoid
  // churning the OS geofence list.
  static Future<void> _maybeSync() async {
    final enabled = await JourneyStore.routineEnabled();
    final byId = await JourneyStore.placesById();
    final used = (await JourneyStore.usedPlaceIds()).toList()..sort();
    final homeId = await JourneyStore.homePlaceId();
    final home = homeId == null ? null : byId[homeId];

    final signature = [
      enabled,
      'home:$homeId:${home?.stop.latitude},${home?.stop.longitude}',
      for (final id in used)
        '$id:${byId[id]?.stop.latitude},${byId[id]?.stop.longitude}',
    ].join('|');
    if (signature == _lastSignature) return;
    _lastSignature = signature;
    try {
      await sync();
    } catch (e) {
      debugPrint('Routine sync failed: $e');
    }
  }
}
