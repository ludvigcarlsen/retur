//
//  RoutineResolver.swift
//  RuterShortcutWidget
//
//  Routine v2: the widget resolves which trip to show from the device's current
//  location + the saved journeys, instead of the app pushing it. See the Flutter
//  side (JourneyStore) for the data shapes; this mirrors its resolve logic.
//

import Foundation
import CoreLocation

private let appGroup = "group.returwidget"
private let routineRadiusMeters = 300.0

// Stored Flutter shapes (subset we need). Unknown JSON keys (e.g. `category`) are
// ignored by Codable, so `StopPlace` is reused as-is for a place's stop.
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

/// The trip the widget should render. With Routine on, resolved from the current
/// location; otherwise the manually-activated trip. Async because location is.
func loadWidgetTrip(completion: @escaping (FlutterData?) -> Void) {
    let defaults = UserDefaults(suiteName: appGroup)
    let stored = decodeTrip(defaults)

    if !(defaults?.bool(forKey: "routineEnabled") ?? false) {
        completion(stored)
        return
    }

    WidgetLocation.shared.fetch { location in
        guard let coord = location?.coordinate,
              let resolved = resolveRoutine(coord, defaults) else {
            completion(stored) // no fix / nothing to show → fall back to manual
            return
        }
        completion(resolved)
    }
}

private func decodeTrip(_ defaults: UserDefaults?) -> FlutterData? {
    guard let s = defaults?.string(forKey: "trip"), let d = s.data(using: .utf8) else { return nil }
    return try? JSONDecoder().decode(FlutterData.self, from: d)
}

private func decodeArray<T: Decodable>(_ defaults: UserDefaults?, _ key: String) -> [T] {
    guard let s = defaults?.string(forKey: key), let d = s.data(using: .utf8),
          let arr = try? JSONDecoder().decode([T].self, from: d) else { return [] }
    return arr
}

private func resolveRoutine(_ coord: CLLocationCoordinate2D, _ defaults: UserDefaults?) -> FlutterData? {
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
        return FlutterData(from: stop(from), to: stop(to), filter: journey.filter, settings: journey.settings)
    }

    // Away → way home. Suppress the degenerate home→home (home not a journey
    // endpoint) by leaving the widget as-is.
    guard let homeId = defaults?.string(forKey: "homePlaceId"), let home = byId[homeId] else { return nil }
    if distance(coord, home.stop) <= routineRadiusMeters { return nil }
    let origin = StopPlace(id: "", name: "Current location", latitude: coord.latitude, longitude: coord.longitude)
    let defaultFilter = Filter(not: ExcludeModes(transportModes: []), walkSpeed: 4.8)
    return FlutterData(from: origin, to: stop(home), filter: defaultFilter, settings: TripSettings(includeFirstWalk: true))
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

/// One-shot location for the widget. Retained as a singleton so the manager
/// outlives the `getTimeline` call (delegate callbacks won't fire otherwise).
final class WidgetLocation: NSObject, CLLocationManagerDelegate {
    static let shared = WidgetLocation()
    private let manager = CLLocationManager()
    private var completion: ((CLLocation?) -> Void)?

    func fetch(_ completion: @escaping (CLLocation?) -> Void) {
        guard manager.isAuthorizedForWidgetUpdates else {
            completion(nil)
            return
        }
        // Prefer the system-maintained cached fix — synchronous, so getTimeline
        // never blocks. A slow/absent requestLocation callback here would hang
        // the provider and make iOS throttle the widget's refresh budget.
        if let cached = manager.location {
            completion(cached)
            return
        }
        self.completion = completion
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        manager.requestLocation()
        // Hard cap: a missing callback must never hang the timeline.
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            self?.finish(self?.manager.location)
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        finish(locations.last)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        finish(nil)
    }

    private func finish(_ location: CLLocation?) {
        let c = completion
        completion = nil
        c?(location)
    }
}
