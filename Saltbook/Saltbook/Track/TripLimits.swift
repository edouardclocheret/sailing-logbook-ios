import Foundation

/// The 8-hour trip limit (the Live Activity lifetime), measured from the start with
/// paused time included.
nonisolated enum TripLimits {
    static let maxDuration: TimeInterval = 8 * 60 * 60
    /// How long before the limit the user is warned.
    static let warningLeadTimes: [TimeInterval] = [30 * 60, 5 * 60]

    static func autoEndDate(forStart start: Date) -> Date {
        start.addingTimeInterval(maxDuration)
    }

    static func remaining(fromStart start: Date, at now: Date) -> TimeInterval {
        max(0, autoEndDate(forStart: start).timeIntervalSince(now))
    }

    static func hasReachedLimit(start: Date, at now: Date) -> Bool {
        remaining(fromStart: start, at: now) <= 0
    }

    static func warningDates(forStart start: Date) -> [Date] {
        let end = autoEndDate(forStart: start)
        return warningLeadTimes.map { end.addingTimeInterval(-$0) }
    }
}
