import Foundation

/// Decides which incoming GPS fixes are stored: dense when turning or changing speed,
/// sparse on a steady course.
nonisolated struct AdaptiveSampler: Sendable {
    /// Never store two fixes closer together than this.
    var minInterval: TimeInterval = 2
    /// Always store a fix at least this often.
    var maxInterval: TimeInterval = 30
    /// Course change (degrees) that triggers a fix.
    var courseChange: Double = 10
    /// Speed change (m/s) that triggers a fix. About 0.5 kn.
    var speedChange: Double = 0.26
    /// Below this speed (m/s) the course is noise and is ignored. About 1 kn.
    var minSpeedForCourse: Double = 0.5
    var maxAccuracy: Double = 50

    private(set) var lastKept: TrackSample?

    mutating func shouldKeep(_ sample: TrackSample) -> Bool {
        guard sample.horizontalAccuracy >= 0, sample.horizontalAccuracy <= maxAccuracy else { return false }
        guard let last = lastKept, last.segment == sample.segment else {
            lastKept = sample
            return true
        }
        let elapsed = sample.timestamp.timeIntervalSince(last.timestamp)
        guard elapsed >= minInterval else { return false }

        // Compared with the last stored fix, so slow drifts accumulate until they trigger.
        var keep = elapsed >= maxInterval
        if !keep, let speed = sample.speed, let lastSpeed = last.speed {
            keep = abs(speed - lastSpeed) >= speedChange
        }
        if !keep, let course = sample.course, let lastCourse = last.course,
           let speed = sample.speed, speed >= minSpeedForCourse {
            keep = Geo.angleDifference(course, lastCourse) >= courseChange
        }
        if keep {
            lastKept = sample
        }
        return keep
    }
}
