import Foundation

/// Display units. Internal values are always SI (m, m/s).
nonisolated enum SpeedUnit: String, CaseIterable, Identifiable, Sendable {
    case knots, kilometersPerHour, milesPerHour

    static let storageKey = "speedUnit"

    var id: Self { self }

    var unit: UnitSpeed {
        switch self {
        case .knots: .knots
        case .kilometersPerHour: .kilometersPerHour
        case .milesPerHour: .milesPerHour
        }
    }

    func value(fromMetersPerSecond speed: Double) -> Double {
        Measurement(value: speed, unit: UnitSpeed.metersPerSecond).converted(to: unit).value
    }

    func formatted(_ metersPerSecond: Double) -> String {
        Measurement(value: value(fromMetersPerSecond: metersPerSecond), unit: unit)
            .formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(1))))
    }
}

nonisolated enum DistanceUnit: String, CaseIterable, Identifiable, Sendable {
    case nauticalMiles, kilometers, miles

    static let storageKey = "distanceUnit"

    var id: Self { self }

    var unit: UnitLength {
        switch self {
        case .nauticalMiles: .nauticalMiles
        case .kilometers: .kilometers
        case .miles: .miles
        }
    }

    func value(fromMeters distance: Double) -> Double {
        Measurement(value: distance, unit: UnitLength.meters).converted(to: unit).value
    }

    func formatted(_ meters: Double) -> String {
        Measurement(value: value(fromMeters: meters), unit: unit)
            .formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(1))))
    }
}
