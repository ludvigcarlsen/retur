import XCTest
import SwiftUI

final class RenderWidgets: XCTestCase {
    @MainActor
    func testRenderAllWidgets() throws {
        let dir = URL(fileURLWithPath: ProcessInfo.processInfo.environment["WIDGET_SNAPSHOT_DIR"]
            ?? NSTemporaryDirectory())
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let small = CGSize(width: 170, height: 170)
        let medium = CGSize(width: 364, height: 170)

        // Listing fixture: a Home -> Work commute at a fixed morning base,
        // so times read as daytime and the countdown stays correct.
        let base = Date()
        func iso(_ s: TimeInterval) -> String { ISO8601DateFormatter().string(from: base.addingTimeInterval(s)) }
        func leg(_ mode: TransportMode, _ code: String, _ dep: TimeInterval, _ next: TimeInterval, _ head: String, _ stop: String) -> Leg {
            Leg(mode: mode, distance: 100, expectedStartTime: iso(dep), fromPlace: Place(name: stop), line: Line(id: code, publicCode: code), nextLegs: [NextLeg(expectedStartTime: iso(next))], fromEstimatedCall: FromEstimatedCall(destinationDisplay: DestinationDisplay(frontText: head)))
        }
        let legBus = leg(.bus, "30", 4*60, 14*60, "Nydalen", "Grünerløkka")
        let legMetro = leg(.metro, "3", 9*60, 19*60, "Mortensrud", "Jernbanetorget")
        let legTram = leg(.tram, "17", 11*60, 21*60, "Grefsen", "Birkelunden")
        let pattern1 = TripPattern(expectedStartTime: iso(4*60), expectedEndTime: iso(27*60), legs: [legBus, legMetro])
        let pattern2 = TripPattern(expectedStartTime: iso(11*60), expectedEndTime: iso(33*60), legs: [legTram])
        let pattern3 = TripPattern(expectedStartTime: iso(16*60), expectedEndTime: iso(38*60), legs: [legMetro])
        let trip = Trip(tripPatterns: [pattern1, pattern2, pattern3], fromPlace: Place(name: "Home"), toPlace: Place(name: "Work"))

        let tripStd = TripWidgetEntry(date: base, widgetData: TripWidgetData(id: 1, trip: trip.tripPatterns[0], from: "Home", to: "Work"), type: .standard)
        let boardStd = TripBoardWidgetEntry(date: base, widgetData: TripBoardWidgetData(id: 0, trips: trip.tripPatterns, from: "Home", to: "Work", lastUpdated: base), type: .standard)

        let tripNoTrips = TripWidgetEntry(date: Date(), widgetData: TripWidgetData(trip: nil, from: "Home", to: "Work"), type: .noTrips)
        let tripError = TripWidgetEntry(date: Date(), widgetData: TripWidgetData(trip: nil, from: "Home", to: "Work"), type: .error, message: String(localized: "No connection"))
        let boardNoTrips = TripBoardWidgetEntry(date: Date(), widgetData: TripBoardWidgetData(trips: [], from: "Home", to: "Work", lastUpdated: Date()), type: .noTrips)
        let boardError = TripBoardWidgetEntry(date: Date(), widgetData: TripBoardWidgetData(trips: [], from: "Home", to: "Work", lastUpdated: Date()), type: .error, message: String(localized: "No connection"))

        render(TripWidgetSmall(entry: tripStd), small, "trip-small-standard", dir)
        render(TripWidgetMedium(entry: tripStd), medium, "trip-medium-standard", dir)
        render(TripWidgetSmall(entry: .previewEntryExpired), small, "trip-small-expired", dir)
        render(TripWidgetMedium(entry: .previewEntryExpired), medium, "trip-medium-expired", dir)
        render(TripWidgetSmall(entry: tripNoTrips), small, "trip-small-nodepartures", dir)
        render(TripWidgetMedium(entry: tripNoTrips), medium, "trip-medium-nodepartures", dir)
        render(TripWidgetSmall(entry: tripError), small, "trip-small-noconnection", dir)
        render(TripWidgetMedium(entry: tripError), medium, "trip-medium-noconnection", dir)
        render(TripWidgetSmall(entry: .previewEntryNoData), small, "trip-small-nodata", dir)
        render(TripWidgetMedium(entry: .previewEntryNoData), medium, "trip-medium-nodata", dir)

        render(TripBoardWidgetSmall(entry: boardStd), small, "board-small-standard", dir)
        render(TripBoardWidgetMedium(entry: boardStd), medium, "board-medium-standard", dir)
        render(TripBoardWidgetSmall(entry: .previewEntryExpired), small, "board-small-expired", dir)
        render(TripBoardWidgetMedium(entry: .previewEntryExpired), medium, "board-medium-expired", dir)
        render(TripBoardWidgetSmall(entry: boardNoTrips), small, "board-small-nodepartures", dir)
        render(TripBoardWidgetMedium(entry: boardNoTrips), medium, "board-medium-nodepartures", dir)
        render(TripBoardWidgetSmall(entry: boardError), small, "board-small-noconnection", dir)
        render(TripBoardWidgetMedium(entry: boardError), medium, "board-medium-noconnection", dir)
        render(TripBoardWidgetSmall(entry: .previewEntryNoData), small, "board-small-nodata", dir)
        render(TripBoardWidgetMedium(entry: .previewEntryNoData), medium, "board-medium-nodata", dir)
    }

    @MainActor
    private func render<V: View>(_ view: V, _ size: CGSize, _ name: String, _ dir: URL) {
        for (suffix, scheme) in [("light", ColorScheme.light), ("dark", ColorScheme.dark)] {
            let content = view
                .frame(width: size.width, height: size.height)
                .background(Color.widgetBackground)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .environment(\.colorScheme, scheme)
            let renderer = ImageRenderer(content: content)
            renderer.scale = 3
            guard let image = renderer.uiImage, let data = image.pngData() else { continue }
            try? data.write(to: dir.appendingPathComponent("\(name)-\(suffix).png"))
        }
    }
}
