import Foundation

nonisolated enum SpeedBand: String, CaseIterable, Sendable {
    case slow, medium, fast
}

/// Speed thresholds in m/s. The defaults are the mockup values (< 4, 4–6, > 6 kn).
nonisolated struct SpeedBands: Equatable, Sendable {
    var mediumFrom: Double
    var fastFrom: Double

    static let `default` = SpeedBands(
        mediumFrom: Measurement(value: 4, unit: UnitSpeed.knots).converted(to: .metersPerSecond).value,
        fastFrom: Measurement(value: 6, unit: UnitSpeed.knots).converted(to: .metersPerSecond).value
    )

    func band(for speed: Double) -> SpeedBand {
        if speed >= fastFrom { return .fast }
        if speed >= mediumFrom { return .medium }
        return .slow
    }
}

nonisolated struct TrackStats: Equatable, Sendable {
    /// Distance sailed in meters, excluding time at anchor.
    var distance: Double = 0
    /// Wall-clock time from start to end, paused time included.
    var duration: TimeInterval = 0
    /// Time under way: excludes paused segments and time at anchor.
    var movingTime: TimeInterval = 0
    var pausedTime: TimeInterval = 0
    /// Recorded time spent stopped for at least `minAnchorDuration`.
    var anchorTime: TimeInterval = 0
    /// When the detected stops happened, for shading the speed chart.
    var anchorIntervals: [DateInterval] = []
    /// Distance over moving time, in m/s.
    var averageSpeed: Double?
    /// Highest speed held for at least `sustainDuration`, in m/s.
    var maxSpeed: Double?
    var maxSpeedDate: Date?
    var timeInBands: [SpeedBand: TimeInterval] = [:]

    /// "At anchor" as shown to the user: detected stops plus paused time, since
    /// pausing is usually a stop at anchor (e.g. lunch).
    var timeAtAnchor: TimeInterval { anchorTime + pausedTime }
}

nonisolated struct TrackStatsCalculator: Sendable {
    /// Below this speed (m/s) the boat counts as stopped. 0.5 kn.
    var stoppedSpeed = 0.2572
    /// A stop at least this long counts as time at anchor; shorter stops count as moving.
    var minAnchorDuration: TimeInterval = 180
    /// A speed must be held at least this long to count as max speed.
    var sustainDuration: TimeInterval = 5
    /// Fixes less accurate than this (meters) are ignored.
    var maxAccuracy: Double = 50
    var smoothingHalfWindow: TimeInterval = 5
    /// Legs longer than this (a gap in the fixes) use their average speed from
    /// positions, since the speeds at either end say nothing about the gap.
    var longLegDuration: TimeInterval = 60
    var bands = SpeedBands.default

    /// A stretch between two consecutive samples of the same segment.
    private struct Leg {
        let start: Date
        let duration: TimeInterval
        let distance: Double
        let speed: Double
        let isStopped: Bool
    }

    /// - Parameters:
    ///   - samples: Raw track samples, in any order.
    ///   - end: End of the trip, or "now" while it's still recording.
    func stats(for samples: [TrackSample], start: Date, end: Date, pauses: [PauseInterval]) -> TrackStats {
        let samples = samples
            .filter { $0.horizontalAccuracy >= 0 && $0.horizontalAccuracy <= maxAccuracy }
            .sorted { $0.timestamp < $1.timestamp }
        let smoothed = SpeedSmoother.smoothedSpeeds(samples, halfWindow: smoothingHalfWindow)
        let ranges = TrackSample.segmentRanges(samples)

        var stats = TrackStats()
        stats.duration = max(0, end.timeIntervalSince(start))
        stats.pausedTime = pausedTime(pauses, start: start, end: end)

        for range in ranges {
            let legs = range.dropLast().map { i in
                let duration = samples[i + 1].timestamp.timeIntervalSince(samples[i].timestamp)
                let distance = Geo.distance(samples[i], samples[i + 1])
                let speed = duration > longLegDuration
                    ? distance / duration
                    : (smoothed[i] + smoothed[i + 1]) / 2
                return Leg(
                    start: samples[i].timestamp,
                    duration: duration,
                    distance: distance,
                    speed: speed,
                    isStopped: speed < stoppedSpeed
                )
            }
            accumulate(legs, into: &stats)
        }

        if stats.movingTime > 0 {
            stats.averageSpeed = stats.distance / stats.movingTime
        }
        let raw = SpeedSmoother.effectiveSpeeds(samples)
        if let top = sustainedMax(samples, speeds: raw, ranges: ranges) {
            stats.maxSpeed = top.speed
            stats.maxSpeedDate = top.date
        }
        return stats
    }

    private func accumulate(_ legs: [Leg], into stats: inout TrackStats) {
        func addMoving(_ leg: Leg) {
            stats.movingTime += leg.duration
            stats.distance += leg.distance
            stats.timeInBands[bands.band(for: leg.speed), default: 0] += leg.duration
        }

        var i = 0
        while i < legs.count {
            guard legs[i].isStopped else {
                addMoving(legs[i])
                i += 1
                continue
            }
            var j = i
            var stopTime = 0.0
            while j < legs.count, legs[j].isStopped {
                stopTime += legs[j].duration
                j += 1
            }
            if stopTime >= minAnchorDuration {
                // Excluded from distance too, so GPS jitter at anchor doesn't add miles.
                stats.anchorTime += stopTime
                stats.anchorIntervals.append(DateInterval(start: legs[i].start, duration: stopTime))
            } else {
                legs[i..<j].forEach(addMoving)
            }
            i = j
        }
    }

    /// Max over the track of the lowest speed seen across a span of at least
    /// `sustainDuration`, so a single-fix spike never counts.
    private func sustainedMax(
        _ samples: [TrackSample],
        speeds: [Double],
        ranges: [Range<Int>]
    ) -> (speed: Double, date: Date)? {
        var best: (speed: Double, date: Date)?
        for range in ranges {
            var j = range.lowerBound
            for i in range {
                j = max(j, i)
                while j < range.upperBound,
                      samples[j].timestamp.timeIntervalSince(samples[i].timestamp) < sustainDuration {
                    j += 1
                }
                guard j < range.upperBound else { break }
                let window = speeds[i...j]
                guard let held = window.min(), held > (best?.speed ?? 0),
                      let peak = window.indices.max(by: { speeds[$0] < speeds[$1] })
                else { continue }
                best = (held, samples[peak].timestamp)
            }
        }
        return best
    }

    private func pausedTime(_ pauses: [PauseInterval], start: Date, end: Date) -> TimeInterval {
        pauses.reduce(0) { total, pause in
            let from = max(pause.start, start)
            let to = min(pause.end ?? end, end)
            return total + max(0, to.timeIntervalSince(from))
        }
    }
}
