import SwiftUI

enum Appearance: String, CaseIterable, Identifiable {
    case system, light, dark

    static let storageKey = "appearance"

    var id: Self { self }

    var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
    }

    var label: String {
        switch self {
        case .system: String(localized: "System")
        case .light: String(localized: "Light")
        case .dark: String(localized: "Dark")
        }
    }
}

extension SpeedUnit {
    var label: String {
        switch self {
        case .knots: String(localized: "Knots")
        case .kilometersPerHour: String(localized: "Kilometers per hour")
        case .milesPerHour: String(localized: "Miles per hour")
        }
    }

    var symbol: String {
        switch self {
        case .knots: String(localized: "kn", comment: "Knots, unit symbol")
        case .kilometersPerHour: String(localized: "km/h", comment: "Kilometers per hour, unit symbol")
        case .milesPerHour: String(localized: "mph", comment: "Miles per hour, unit symbol")
        }
    }

    /// The number alone, one decimal, e.g. "6.4".
    func number(_ metersPerSecond: Double) -> String {
        value(fromMetersPerSecond: metersPerSecond).formatted(.number.precision(.fractionLength(1)))
    }
}

extension DistanceUnit {
    var label: String {
        switch self {
        case .nauticalMiles: String(localized: "Nautical miles")
        case .kilometers: String(localized: "Kilometers")
        case .miles: String(localized: "Miles")
        }
    }

    var symbol: String {
        switch self {
        case .nauticalMiles: String(localized: "nm", comment: "Nautical miles, unit symbol")
        case .kilometers: String(localized: "km", comment: "Kilometers, unit symbol")
        case .miles: String(localized: "mi", comment: "Miles, unit symbol")
        }
    }

    func number(_ meters: Double) -> String {
        value(fromMeters: meters).formatted(.number.precision(.fractionLength(1)))
    }
}
