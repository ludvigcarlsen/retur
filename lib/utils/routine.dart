import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:native_geofence/native_geofence.dart';
import 'package:retur/utils/journey_store.dart';

const _appGroup = 'group.returwidget';
const _radiusMeters = 300.0;

/// Geofence enter handler. Runs in a background isolate — the app may be killed.
@pragma('vm:entry-point')
Future<void> routineGeofenceCallback(GeofenceCallbackParams params) async {
  if (params.event != GeofenceEvent.enter) return;
  // The background isolate needs the app group set before touching widget data.
  await HomeWidget.setAppGroupId(_appGroup);
  final journeys = await JourneyStore.load();
  for (final geofence in params.geofences) {
    final placeId = geofence.id;
    for (final journey in journeys) {
      if (journey.fromPlaceId == placeId || journey.toPlaceId == placeId) {
        await JourneyStore.activateFromAnchor(journey, placeId);
        return;
      }
    }
  }
}

/// One geofence per place used by a journey (deduped — a shared place is a
/// single geofence), kept in sync with the stored journeys.
class Routine {
  static final _mgr = NativeGeofenceManager.instance;
  static String? _lastSignature;

  static Future<void> sync() async {
    await _mgr.initialize();
    await _mgr.removeAllGeofences();
    if (!await JourneyStore.routineEnabled()) return;

    final used = await JourneyStore.usedPlaceIds();
    final byId = await JourneyStore.placesById();
    for (final id in used) {
      final place = byId[id];
      if (place == null) continue;
      try {
        await _mgr.createGeofence(
          Geofence(
            id: id,
            location: Location(
                latitude: place.stop.latitude, longitude: place.stop.longitude),
            radiusMeters: _radiusMeters,
            triggers: {GeofenceEvent.enter},
            // Fire on creation if already inside, so enabling Routine while at a
            // place resolves that journey immediately.
            iosSettings: const IosGeofenceSettings(initialTrigger: true),
            androidSettings: const AndroidGeofenceSettings(
                initialTriggers: {GeofenceEvent.enter}),
          ),
          routineGeofenceCallback,
        );
      } catch (e) {
        // e.g. Android requires background location to register a geofence;
        // tolerate it — they register once "Allow all the time" is granted.
        debugPrint('Routine: geofence $id not registered: $e');
      }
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

  // Re-register only when the geofence-relevant data actually changes (not on
  // every active-journey switch), to avoid churning the OS geofence list.
  static Future<void> _maybeSync() async {
    final enabled = await JourneyStore.routineEnabled();
    final used = (await JourneyStore.usedPlaceIds()).toList()..sort();
    final byId = await JourneyStore.placesById();

    final signature = [
      enabled,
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
