import Foundation
import SwiftData

/// A stored GPS fix. Holds the raw values only; smoothed speeds are derived.
@Model
final class TrackPoint {
    var timestamp = Date.now
    var latitude = 0.0
    var longitude = 0.0
    /// Raw speed over ground in m/s, nil when the fix had no valid speed.
    var speed: Double?
    /// Raw course over ground in degrees, nil when invalid.
    var course: Double?
    var horizontalAccuracy = 0.0
    /// Increments on each resume, so paused gaps are never joined.
    var segment = 0
    var trip: Trip?

    init(_ sample: TrackSample) {
        timestamp = sample.timestamp
        latitude = sample.latitude
        longitude = sample.longitude
        speed = sample.speed
        course = sample.course
        horizontalAccuracy = sample.horizontalAccuracy
        segment = sample.segment
    }

    var sample: TrackSample {
        TrackSample(
            timestamp: timestamp,
            latitude: latitude,
            longitude: longitude,
            speed: speed,
            course: course,
            horizontalAccuracy: horizontalAccuracy,
            segment: segment
        )
    }
}
