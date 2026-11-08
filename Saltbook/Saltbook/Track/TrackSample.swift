import Foundation

/// A single GPS fix as used by the track math. Plain value type so the math stays
/// testable and independent of SwiftData and Core Location.
nonisolated struct TrackSample: Equatable, Sendable {
    var timestamp: Date
    var latitude: Double
    var longitude: Double
    /// Speed over ground in m/s, or nil when the fix had no valid speed.
    var speed: Double?
    /// Course over ground in degrees (0–360), or nil when invalid.
    var course: Double?
    /// Horizontal accuracy in meters. Negative means the fix is invalid.
    var horizontalAccuracy: Double
    /// Recording segment. Increments on each resume so paused gaps are never joined.
    var segment: Int

    init(
        timestamp: Date,
        latitude: Double,
        longitude: Double,
        speed: Double? = nil,
        course: Double? = nil,
        horizontalAccuracy: Double = 5,
        segment: Int = 0
    ) {
        self.timestamp = timestamp
        self.latitude = latitude
        self.longitude = longitude
        self.speed = speed
        self.course = course
        self.horizontalAccuracy = horizontalAccuracy
        self.segment = segment
    }

    /// Index ranges of consecutive samples sharing the same segment.
    static func segmentRanges(_ samples: [TrackSample]) -> [Range<Int>] {
        var ranges: [Range<Int>] = []
        var start = 0
        for i in samples.indices.dropFirst() where samples[i].segment != samples[i - 1].segment {
            ranges.append(start..<i)
            start = i
        }
        if !samples.isEmpty {
            ranges.append(start..<samples.count)
        }
        return ranges
    }
}

/// A paused stretch of a trip. `end` is nil while the trip is still paused.
nonisolated struct PauseInterval: Codable, Equatable, Hashable, Sendable {
    var start: Date
    var end: Date?
}
