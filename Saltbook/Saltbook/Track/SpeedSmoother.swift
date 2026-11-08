import Foundation

/// Light smoothing of speed over ground to remove GPS jitter. Raw values are never
/// modified; smoothed values are derived on demand.
nonisolated enum SpeedSmoother {
    /// Speed of each sample in m/s: the GPS speed when valid, otherwise derived from
    /// the distance to the previous sample in the same segment (or the next one, for
    /// the first sample of a segment).
    static func effectiveSpeeds(_ samples: [TrackSample]) -> [Double] {
        samples.indices.map { i in
            if let speed = samples[i].speed, speed >= 0 {
                return speed
            }
            return derivedSpeed(samples, from: i - 1, to: i)
                ?? derivedSpeed(samples, from: i, to: i + 1)
                ?? 0
        }
    }

    private static func derivedSpeed(_ samples: [TrackSample], from a: Int, to b: Int) -> Double? {
        guard samples.indices.contains(a), samples.indices.contains(b),
              samples[a].segment == samples[b].segment
        else { return nil }
        let dt = samples[b].timestamp.timeIntervalSince(samples[a].timestamp)
        guard dt > 0 else { return nil }
        return Geo.distance(samples[a], samples[b]) / dt
    }

    /// Mean of the effective speeds within ±`halfWindow` seconds of each sample,
    /// never crossing a segment boundary. Samples must be sorted by timestamp.
    static func smoothedSpeeds(_ samples: [TrackSample], halfWindow: TimeInterval = 5) -> [Double] {
        let raw = effectiveSpeeds(samples)
        var result = raw
        for range in TrackSample.segmentRanges(samples) {
            // Sliding window [low, high) with a running sum.
            var low = range.lowerBound
            var high = range.lowerBound
            var sum = 0.0
            for i in range {
                let time = samples[i].timestamp
                while high < range.upperBound, samples[high].timestamp.timeIntervalSince(time) <= halfWindow {
                    sum += raw[high]
                    high += 1
                }
                while time.timeIntervalSince(samples[low].timestamp) > halfWindow {
                    sum -= raw[low]
                    low += 1
                }
                result[i] = sum / Double(high - low)
            }
        }
        return result
    }
}
