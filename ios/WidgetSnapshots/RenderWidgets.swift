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

        let t = Response.default.data.trip
        let tripNoTrips = TripWidgetEntry(date: Date(), widgetData: TripWidgetData(trip: nil, from: t.fromPlace.name, to: t.toPlace.name), type: .noTrips)
        let tripError = TripWidgetEntry(date: Date(), widgetData: TripWidgetData(trip: nil, from: t.fromPlace.name, to: t.toPlace.name), type: .error, message: String(localized: "No connection"))
        let boardNoTrips = TripBoardWidgetEntry(date: Date(), widgetData: TripBoardWidgetData(trips: [], from: t.fromPlace.name, to: t.toPlace.name, lastUpdated: Date()), type: .noTrips)
        let boardError = TripBoardWidgetEntry(date: Date(), widgetData: TripBoardWidgetData(trips: [], from: t.fromPlace.name, to: t.toPlace.name, lastUpdated: Date()), type: .error, message: String(localized: "No connection"))

        render(TripWidgetSmall(entry: .previewEntry1), small, "trip-small-standard", dir)
        render(TripWidgetMedium(entry: .previewEntry1), medium, "trip-medium-standard", dir)
        render(TripWidgetSmall(entry: .previewEntryExpired), small, "trip-small-expired", dir)
        render(TripWidgetMedium(entry: .previewEntryExpired), medium, "trip-medium-expired", dir)
        render(TripWidgetSmall(entry: tripNoTrips), small, "trip-small-nodepartures", dir)
        render(TripWidgetMedium(entry: tripNoTrips), medium, "trip-medium-nodepartures", dir)
        render(TripWidgetSmall(entry: tripError), small, "trip-small-noconnection", dir)
        render(TripWidgetMedium(entry: tripError), medium, "trip-medium-noconnection", dir)
        render(TripWidgetSmall(entry: .previewEntryNoData), small, "trip-small-nodata", dir)
        render(TripWidgetMedium(entry: .previewEntryNoData), medium, "trip-medium-nodata", dir)

        render(TripBoardWidgetSmall(entry: .previewEntry1), small, "board-small-standard", dir)
        render(TripBoardWidgetMedium(entry: .previewEntry1), medium, "board-medium-standard", dir)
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
