//
//  RoutineResolver.swift
//  Runner
//
//  Routine v2: the APP resolves which trip the widget shows from the device's
//  current location (via significant-location-change in AppDelegate), and writes
//  it to the shared `trip` key. The widget stays dumb (reads `trip`), so its
//  departure refresh is unaffected. Mirrors the Flutter-side data shapes.
//

import Foundation
import CoreLocation
import WidgetKit

private let appGroup = "group.returwidget"
private let routineRadiusMeters = 300.0

// Stored Flutter shapes (subset). Unknown JSON keys (e.g. `category`) are ignored
// by Codable, so `StopPlace` is reused as-is for a place's stop.
private struct StoredPlace: Codable {
    let id: String
    let label: String?
    let stop: StopPlace
}

private struct StoredJourney: Codable {
    let id: String?
    let fromPlaceId: String
    let toPlaceId: String
    let order: Int
    let filter: Filter
    let settings: TripSettings
}

/// Resolve the trip for [coord] and push it to the widget. Called from the
/// significant-location-change handler. No-op (leaves the manual trip) when
/// Routine is off or there's nothing to show.
func applyRoutine(_ coord: CLLocationCoordinate2D) {
    let defaults = UserDefaults(suiteName: appGroup)
    guard defaults?.bool(forKey: "routineEnabled") ?? false else { return }
    guard let resolved = resolveRoutine(coord, defaults),
          let data = try? JSONEncoder().encode(resolved.trip),
          let json = String(data: data, encoding: .utf8) else { return }
    defaults?.set(json, forKey: "trip")
    WidgetCenter.shared.reloadAllTimelines()
}

/// Resolve the trip for [coord] and return it as JSON, without touching the
/// widget. The app calls this over the method channel (passing its foreground
/// fix) so its screen shows the same trip the widget does. nil when Routine is
/// off or there's nothing to show.
func resolveRoutineJson(_ coord: CLLocationCoordinate2D) -> String? {
    let defaults = UserDefaults(suiteName: appGroup)
    guard defaults?.bool(forKey: "routineEnabled") ?? false,
          let resolved = resolveRoutine(coord, defaults) else { return nil }
    let payload = ChannelTrip(
        from: resolved.trip.from, to: resolved.trip.to,
        filter: resolved.trip.filter, settings: resolved.trip.settings,
        journeyId: resolved.journeyId)
    guard let data = try? JSONEncoder().encode(payload) else { return nil }
    return String(data: data, encoding: .utf8)
}

private struct ChannelTrip: Encodable {
    let from: StopPlace
    let to: StopPlace
    let filter: Filter
    let settings: TripSettings
    let journeyId: String?
}

private func decodeArray<T: Decodable>(_ defaults: UserDefaults?, _ key: String) -> [T] {
    guard let s = defaults?.string(forKey: key), let d = s.data(using: .utf8),
          let arr = try? JSONDecoder().decode([T].self, from: d) else { return [] }
    return arr
}

private func resolveRoutine(_ coord: CLLocationCoordinate2D, _ defaults: UserDefaults?) -> (trip: FlutterData, journeyId: String?)? {
    let places: [StoredPlace] = decodeArray(defaults, "places")
    let journeys: [StoredJourney] = decodeArray(defaults, "journeys")
    let byId = Dictionary(places.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
    let activeId = defaults?.string(forKey: "activeId")

    // At a saved place → show that place's journey (anchor-direction flip).
    if let here = nearestPlace(coord, places) {
        guard let journey = journeyForAnchor(journeys, here.id, activeId) else { return nil }
        let outbound = here.id == journey.fromPlaceId
        let fromId = outbound ? journey.fromPlaceId : journey.toPlaceId
        let toId = outbound ? journey.toPlaceId : journey.fromPlaceId
        guard let from = byId[fromId], let to = byId[toId] else { return nil }
        return (FlutterData(from: stop(from), to: stop(to), filter: journey.filter, settings: journey.settings), journey.id)
    }

    // Away → way home. (If Entur returns no trip — e.g. too close to walk — the
    // widget shows its no-trips state; the manual trip is untouched.)
    guard let homeId = defaults?.string(forKey: "homePlaceId"), let home = byId[homeId] else { return nil }
    let origin = StopPlace(id: "", name: "Your location", latitude: coord.latitude, longitude: coord.longitude)
    let defaultFilter = Filter(not: ExcludeModes(transportModes: []), walkSpeed: 4.8)
    return (FlutterData(from: origin, to: stop(home), filter: defaultFilter, settings: TripSettings(includeFirstWalk: true)), nil)
}

private func nearestPlace(_ coord: CLLocationCoordinate2D, _ places: [StoredPlace]) -> StoredPlace? {
    var best: StoredPlace?
    var bestDistance = routineRadiusMeters
    for p in places where distance(coord, p.stop) <= bestDistance {
        bestDistance = distance(coord, p.stop)
        best = p
    }
    return best
}

private func journeyForAnchor(_ journeys: [StoredJourney], _ placeId: String, _ activeId: String?) -> StoredJourney? {
    let anchored = journeys.filter { $0.fromPlaceId == placeId || $0.toPlaceId == placeId }
    if anchored.isEmpty { return nil }
    if let active = anchored.first(where: { $0.id == activeId }) { return active }
    return anchored.sorted { $0.order < $1.order }.first
}

// Use the place's display name (label ?? stop name) as the widget header, like
// the Flutter side; routing is unaffected (Entur uses the id + coordinates).
private func stop(_ p: StoredPlace) -> StopPlace {
    StopPlace(id: p.stop.id, name: p.label ?? p.stop.name, latitude: p.stop.latitude, longitude: p.stop.longitude)
}

private func distance(_ coord: CLLocationCoordinate2D, _ stop: StopPlace) -> Double {
    CLLocation(latitude: coord.latitude, longitude: coord.longitude)
        .distance(from: CLLocation(latitude: stop.latitude, longitude: stop.longitude))
}
