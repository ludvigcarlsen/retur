import WidgetKit
import SwiftUI
import AppIntents


struct OverflowCard : View {
    var count: Int
    
    var body: some View {
        Text("+\(count)")
            .padding(5)
            .background(Color.buttonBackground)
            .cornerRadius(5)
            .foregroundColor(Color.buttonForeground)
            .font(.system(size: 8, weight: .bold))
            .lineLimit(1)
            .fixedSize()
    }
}

struct EmptyView : View {
    let message: String
    
    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Image("rutine_mark", bundle: .widget)
                .resizable().scaledToFit()
                .frame(height: 22)
                .foregroundColor(Color.onWidgetBackground)
                .opacity(0.3)
            StatusPill(text: message)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(15)
        .font(.system(size: 12))
        .widgetBackground(Color.widgetBackground)
    }
}

struct TransportModeCard : View {
    var mode: TransportMode
    var publicCode: String?
    var destinationDisplay: String?
    
    var body: some View {
        let isFoot = mode == .foot
        HStack(spacing: 3) {
            HStack(alignment: .center, spacing: 1.5) {

                Image(mode.rawValue, bundle: .widget).resizable().scaledToFit().frame(width: 13)
                publicCode.map { Text($0).font(.system(size: 12, weight: .bold)).padding(0).lineLimit(1).fixedSize().padding(0) }
            }
            .padding(3)
            .background(isFoot ? Color.onWidgetBackground.opacity(0.12) : TransportMode.transportModeColors[mode])
            .cornerRadius(5)
            .foregroundColor(isFoot ? Color.onWidgetBackground : .white)

            destinationDisplay.map { Text($0).lineLimit(1).padding(.trailing, 3).font(.system(size: 11)) }
        }

        .background(Color.onWidgetBackground.opacity(0.05))
        .cornerRadius(5)

    }
}

struct TimerText : View {
    let startTime: String
    let width: CGFloat?
    let opacity: CGFloat
    let alignment: TextAlignment
    
    var body: some View {
        if (UIDevice.current.systemVersion == "16.0") {
            Text("")
        } else {
            Text("\(ISO8601DateFormatter().date(from: startTime)!, style: .timer)")
                .bold()
                .multilineTextAlignment(alignment)
                .padding(.top, -3).frame(width: width)
                .opacity(opacity)
        }
    }
}


func minutesFromNow(iso8601Date: String) -> Int {
    let dateFormatter = ISO8601DateFormatter()
    guard let date = dateFormatter.date(from: iso8601Date) else {
        return 0 // TODO return nil?
    }
    return Int(date.timeIntervalSinceNow / 60)
}


func isoDateTohhmm(isoDate: String) -> String {
    let date = ISO8601DateFormatter().date(from: isoDate)!
    return date.toHHMM()
}


extension Date {
    func toHHMM() -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "HH:mm"
        return dateFormatter.string(from: self)
    }
    
    func isWithin(seconds: Double) -> Bool {
        return Date().timeIntervalSince(self).magnitude < seconds
    }
}

func removeFirstFootLeg(legs: inout [Leg]) {
    if let firstLeg = legs.first, firstLeg.mode == TransportMode.foot {
        legs.removeFirst()
    }
}

func removeFirstFootLegFromPatterns(patterns: inout [TripPattern]) {
    for i in patterns.indices {
        removeFirstFootLeg(legs: &patterns[i].legs)
    }
}

// Origin name for the widget header. With the first walk included it's the
// favorite label; with the leading walk stripped, the listed times are
// departures from the boarding stop, so we show that stop instead of the label.
func originDisplayName(firstPattern: TripPattern, label: String, includeFirstWalk: Bool, isWayHome: Bool = false) -> String {
    // Routine way-home: origin is a coordinate ("Your location"), so show the
    // boarding stop instead — tells the user where to walk to. The walk leg is
    // still shown. Saved journeys are unaffected (isWayHome false).
    if isWayHome {
        return firstPattern.legs.first(where: { $0.mode != .foot })?.fromPlace.name ?? String(localized: "Your location")
    }
    if includeFirstWalk { return label }
    guard firstPattern.legs.first?.mode == .foot else { return label }
    return firstPattern.legs.first(where: { $0.mode != .foot })?.fromPlace.name ?? label
}

func wayHomeAwareName(_ place: StopPlace) -> String {
    (place.id ?? "").isEmpty ? String(localized: "Your location") : place.name
}

extension WidgetConfiguration {
    func contentMarginsDisabledIfAvailable() -> some WidgetConfiguration {
        if #available(iOSApplicationExtension 17.0, *) {
            return self.contentMarginsDisabled()
        } else {
            return self
        }
    }
}

extension View {
    func widgetBackground(_ color: Color) -> some View {
        if #available(iOS 17.0, *) {
            return containerBackground(color, for: .widget)
        } else {
            return background(color)
        }
    }
    
    func invalidateIfAvailable() -> some View {
        if #available(iOS 17.0, *) {
            return self.invalidatableContent()
        }
        return self
    }
    
    func transitionifAvailable() -> some View {
        if #available(iOS 16.0, *) {
            return self.transition(.push(from: .bottom))
        }
        return self
    }
}

final class WidgetBundleToken {}

extension Bundle {
    static let widget = Bundle(for: WidgetBundleToken.self)
}

extension Color {
    /// Appearance-aware colorsets (Assets.xcassets); follow the device light/dark setting.
    static let widgetBackground = Color("WidgetBackground", bundle: .widget)
    static let onWidgetBackground = Color("OnWidgetBackground", bundle: .widget)
    static let buttonBackground = Color("ButtonBackground", bundle: .widget)
    static let buttonForeground = Color("ButtonForeground", bundle: .widget)
    static let railLine = Color("RailLine", bundle: .widget)
    static let railPin = Color("RailPin", bundle: .widget)
}

func handleNetworkError(_ error: Error) -> String {
    if let urlError = error as? URLError {
        switch urlError.code {
        case .notConnectedToInternet:
            return String(localized: "No connection")
        default:
            break
        }
    }
    return String(localized: "Something went wrong")
}

// TODO figure out button animations

@ViewBuilder
func refreshWrapperView(@ViewBuilder content: () -> some View) -> some View {
    if #available(iOS 17.0, *) {
        Button(intent: RefreshWidgetIntent()) {
            content()
        }
        .buttonStyle(.plain)
        //.background(Color.buttonBackground.opacity(0.2))
        //.cornerRadius(10)
        //.padding(0)
    } else {
        content()
    }
}

@ViewBuilder
func swapWrapperView(@ViewBuilder content: () -> some View) -> some View {
    if #available(iOS 17.0, *) {
        Button(intent: SwapWidgetIntent()) {
            content()
        }
        .buttonStyle(.plain)
        //.background(Color.buttonBackground.opacity(0.2))
        //.cornerRadius(10)
        //.padding(0)

    } else {
        content()
    }
}

struct RailMarks: View {
    let rowHeight: CGFloat
    let gap: CGFloat
    let fontSize: CGFloat
    let size: CGFloat

    private var dotSize: CGFloat { size * 0.72 }
    private var lineWidth: CGFloat { min(max(size * 0.11, 1), 2) }
    private var slot: CGFloat { size * 0.9 }
    private var baseline: CGFloat { fontSize * 0.28 }
    private var fromCenter: CGFloat { rowHeight / 2 }
    private var toCenter: CGFloat { rowHeight * 1.5 + gap }
    private var total: CGFloat { rowHeight * 2 + gap }
    private var pinTop: CGFloat { toCenter + baseline - size }

    var body: some View {
        ZStack(alignment: .top) {
            Color.clear.frame(width: slot, height: total)
            Rectangle()
                .fill(Color.railLine)
                .frame(width: lineWidth, height: pinTop - fromCenter)
                .offset(y: fromCenter)
            Image("dot", bundle: .widget).resizable().scaledToFit()
                .frame(width: dotSize, height: dotSize)
                .offset(y: fromCenter - dotSize / 2)
            Image("pin", bundle: .widget).resizable().scaledToFit()
                .frame(width: size, height: size)
                .foregroundColor(Color.railPin)
                .offset(y: pinTop)
        }
    }
}

struct FromToRail<From: View, To: View>: View {
    let from: From
    let to: To
    let rowHeight: CGFloat
    let gap: CGFloat
    let fontSize: CGFloat
    let size: CGFloat
    var textGap: CGFloat = 8

    var body: some View {
        HStack(alignment: .top, spacing: textGap) {
            RailMarks(rowHeight: rowHeight, gap: gap, fontSize: fontSize, size: size)
            VStack(spacing: gap) {
                from.frame(maxWidth: .infinity, alignment: .leading).frame(height: rowHeight)
                to.frame(maxWidth: .infinity, alignment: .leading).frame(height: rowHeight)
            }
        }
    }
}

struct FromToRailHorizontal<From: View, To: View>: View {
    let from: From
    let to: To
    let size: CGFloat
    var textGap: CGFloat = 10

    private var dotSize: CGFloat { size * 0.72 }
    private var lineWidth: CGFloat { min(max(size * 0.11, 1), 2) }

    var body: some View {
        HStack(spacing: textGap) {
            from
            HStack(spacing: 0) {
                Image("dot", bundle: .widget).resizable().scaledToFit().frame(width: dotSize, height: dotSize)
                Rectangle().fill(Color.railLine).frame(height: lineWidth)
                Image("pin", bundle: .widget).resizable().scaledToFit().frame(width: size, height: size).foregroundColor(Color.railPin)
            }
            to
        }
    }
}

struct SmallFromToRail: View {
    let from: String
    let to: String

    var body: some View {
        FromToRail(
            from: Text(from).bold(),
            to: Text(to).opacity(0.7),
            rowHeight: 16, gap: 3, fontSize: 12, size: 11)
    }
}

struct MediumFromToRail: View {
    let from: String
    let to: String

    var body: some View {
        FromToRail(
            from: Text(from).font(.system(size: 15, weight: .bold)).lineLimit(1),
            to: Text(to).font(.system(size: 15, weight: .bold)).lineLimit(1),
            rowHeight: 40, gap: 16, fontSize: 15, size: 11)
    }
}

struct StatusPill: View {
    let text: String
    var refresh: Bool = false

    var body: some View {
        HStack(spacing: 4) {
            Text(text).lineLimit(2).minimumScaleFactor(0.85)
            if refresh {
                Image(systemName: "arrow.clockwise").imageScale(.small)
            }
        }
        .font(.system(size: 13, weight: .medium))
        .padding(9)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.buttonBackground))
        .foregroundColor(Color.buttonForeground)
    }
}

@ViewBuilder
func refreshPill(_ message: String) -> some View {
    if #available(iOS 17.0, *) {
        Button(intent: RefreshWidgetIntent()) {
            StatusPill(text: message, refresh: true)
        }
        .buttonStyle(.plain)
    } else {
        StatusPill(text: message, refresh: true)
    }
}

@ViewBuilder
func refreshButton(@ViewBuilder content: () -> some View) -> some View {
    if #available(iOS 17.0, *) {
        Button(intent: RefreshWidgetIntent()) {
            content()
        }
        .tint(Color.buttonBackground)
        .foregroundColor(Color.buttonForeground)
        .padding(0)

    } else {
        content()
    }
}






