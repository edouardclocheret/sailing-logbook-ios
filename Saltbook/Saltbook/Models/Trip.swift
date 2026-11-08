import Foundation
import SwiftData

/// One sail, from Start to End. Lasts at most `TripLimits.maxDuration`.
@Model
final class Trip {
    var id = UUID()
    var title: String?
    var startDate = Date.now
    /// Nil while the trip is being recorded.
    var endDate: Date?
    var boatName: String?
    var crew: [String] = []
    /// Beaufort force 0–6, where 6 means "6 or more". Nil when not set.
    var windForce: Int?
    var seaStateRaw: String?
    var pauses: [PauseInterval] = []

    /// Reverse-geocoded when online; nil until then.
    var startPlaceName: String?
    var endPlaceName: String?
    /// True once geocoding has run, even if it found no name (e.g. open water).
    var placesResolved = false

    // Derived from the track when the trip ends, so the list doesn't load every point.
    var summaryDistance: Double?
    var summaryMaxSpeed: Double?
    var previewTrack: [TrackPlotPoint] = []

    @Relationship(deleteRule: .cascade, inverse: \TrackPoint.trip)
    var trackPoints: [TrackPoint] = []

    init(
        title: String? = nil,
        startDate: Date = .now,
        boatName: String? = nil,
        crew: [String] = [],
        windForce: Int? = nil,
        seaState: SeaState? = nil
    ) {
        self.title = title
        self.startDate = startDate
        self.boatName = boatName
        self.crew = crew
        self.windForce = windForce
        self.seaStateRaw = seaState?.rawValue
    }

    var seaState: SeaState? {
        get { seaStateRaw.flatMap(SeaState.init(rawValue:)) }
        set { seaStateRaw = newValue?.rawValue }
    }

    var isRecording: Bool { endDate == nil }

    var isPaused: Bool {
        guard let last = pauses.last else { return false }
        return last.end == nil
    }

    /// Track samples sorted by time. SwiftData relationships are unordered.
    var samples: [TrackSample] {
        trackPoints.map(\.sample).sorted { $0.timestamp < $1.timestamp }
    }

    func stats(
        at now: Date = .now,
        calculator: TrackStatsCalculator = TrackStatsCalculator()
    ) -> TrackStats {
        calculator.stats(for: samples, start: startDate, end: endDate ?? now, pauses: pauses)
    }

    /// Recomputes the cached summary and preview from the raw track.
    func refreshSummary() {
        let samples = samples
        let stats = TrackStatsCalculator().stats(
            for: samples,
            start: startDate,
            end: endDate ?? .now,
            pauses: pauses
        )
        summaryDistance = stats.distance
        summaryMaxSpeed = stats.maxSpeed
        previewTrack = TrackPlot.points(from: samples, maxPoints: Trip.previewPointCount)
    }

    static let previewPointCount = 120
}

nonisolated enum SeaState: String, CaseIterable, Identifiable, Sendable {
    case calm, slight, moderate, rough

    var id: Self { self }
}
