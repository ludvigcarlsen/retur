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
        VStack() {
            Spacer()
            Text(message)
                .padding(9)
                .background(RoundedRectangle(cornerRadius: 15).fill(Color.buttonBackground).opacity(0.1))
                .foregroundColor(Color.buttonForeground)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(EdgeInsets.init(top: 15, leading: 5, bottom: 15, trailing: 5))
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

                Image(mode.rawValue).resizable().scaledToFit().frame(width: 13)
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
        return firstPattern.legs.first(where: { $0.mode != .foot })?.fromPlace.name ?? label
    }
    if includeFirstWalk { return label }
    guard firstPattern.legs.first?.mode == .foot else { return label }
    return firstPattern.legs.first(where: { $0.mode != .foot })?.fromPlace.name ?? label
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

extension Color {
    /// Appearance-aware colorsets (Assets.xcassets); follow the device light/dark setting.
    static let widgetBackground = Color("WidgetBackground")
    static let onWidgetBackground = Color("OnWidgetBackground")
    static let buttonBackground = Color("ButtonBackground")
    static let buttonForeground = Color("ButtonForeground")
    static let railLine = Color("RailLine")
}

func handleNetworkError(_ error: Error) -> String {
    if let urlError = error as? URLError {
        switch urlError.code {
        case .notConnectedToInternet:
            return String(localized: "No connection")
        case .timedOut:
            return String(localized: "Request timed out")
        default:
            return String(localized: "Unknown network error")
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

@ViewBuilder
func refreshLabel(_ message: String) -> some View {
    HStack(spacing: 4) {
        Text(message)
        Image(systemName: "arrow.clockwise").imageScale(.small).opacity(0.5)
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






