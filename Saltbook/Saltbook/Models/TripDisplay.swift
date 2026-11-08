import Foundation

/// Beaufort wind force labels. Force 6 stands for "6 or more".
nonisolated enum Beaufort {
    static let forces = Array(0...6)

    static func shortLabel(_ force: Int) -> String {
        force >= 6 ? "6+" : "\(force)"
    }

    static func description(_ force: Int) -> String {
        switch force {
        case 0: String(localized: "Calm")
        case 1: String(localized: "Light air")
        case 2: String(localized: "Light breeze")
        case 3: String(localized: "Gentle breeze")
        case 4: String(localized: "Moderate breeze")
        case 5: String(localized: "Fresh breeze")
        default: String(localized: "Strong breeze or more")
        }
    }

    static func label(_ force: Int) -> String {
        String(localized: "Force \(shortLabel(force)) · \(description(force))")
    }
}

extension SeaState {
    var label: String {
        switch self {
        case .calm: String(localized: "Calm")
        case .slight: String(localized: "Slight")
        case .moderate: String(localized: "Moderate")
        case .rough: String(localized: "Rough")
        }
    }
}

nonisolated enum TripNaming {
    /// A journal-style title for trips the user hasn't named, from the start time.
    static func defaultTitle(startingAt date: Date, calendar: Calendar = .current) -> String {
        switch calendar.component(.hour, from: date) {
        case 5..<12: String(localized: "Morning sail")
        case 12..<17: String(localized: "Afternoon sail")
        case 17..<21: String(localized: "Evening sail")
        default: String(localized: "Night sail")
        }
    }

    /// "Start → End", a single name when both match, or nil when neither is known.
    static func route(from start: String?, to end: String?) -> String? {
        switch (start, end) {
        case let (start?, end?) where start == end: start
        case let (start?, end?): "\(start) → \(end)"
        case let (start?, nil): start
        case let (nil, end?): end
        case (nil, nil): nil
        }
    }
}

extension Trip {
    var displayTitle: String {
        title ?? TripNaming.defaultTitle(startingAt: startDate)
    }

    var route: String? {
        TripNaming.route(from: startPlaceName, to: endPlaceName)
    }

    /// Wall-clock duration, paused time included.
    var duration: TimeInterval {
        (endDate ?? .now).timeIntervalSince(startDate)
    }

    var draft: TripDraft {
        TripDraft(
            title: title ?? "",
            boatName: boatName ?? "",
            crew: crew,
            windForce: windForce,
            seaState: seaState
        )
    }

    func apply(_ draft: TripDraft) {
        title = draft.title.trimmedNonEmpty
        boatName = draft.boatName.trimmedNonEmpty
        crew = draft.crew
        windForce = draft.windForce
        seaState = draft.seaState
    }
}
