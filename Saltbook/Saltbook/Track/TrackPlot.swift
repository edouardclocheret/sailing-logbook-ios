import Foundation

/// A downsampled track point for drawing maps, thumbnails and the speed chart.
nonisolated struct TrackPlotPoint: Codable, Equatable, Hashable, Sendable {
    var timestamp: Date
    var latitude: Double
    var longitude: Double
    /// Smoothed speed over ground in m/s.
    var speed: Double
    var segment: Int
}

/// Consecutive plot points in the same speed band and segment, drawn as one line.
nonisolated struct BandRun: Equatable, Sendable {
    var band: SpeedBand
    var points: [TrackPlotPoint]
}

nonisolated enum TrackPlot {
    /// Downsamples to at most `maxPoints` (evenly in time order), always keeping the
    /// first and last point of each segment so the line ends where the boat did.
    static func points(
        from samples: [TrackSample],
        maxPoints: Int,
        smoothingHalfWindow: TimeInterval = 5
    ) -> [TrackPlotPoint] {
        let sorted = samples.sorted { $0.timestamp < $1.timestamp }
        guard !sorted.isEmpty, maxPoints > 1 else { return [] }
        let speeds = SpeedSmoother.smoothedSpeeds(sorted, halfWindow: smoothingHalfWindow)
        let stride = max(1, Int((Double(sorted.count) / Double(maxPoints)).rounded(.up)))

        var keep = Set<Int>()
        for range in TrackSample.segmentRanges(sorted) {
            keep.insert(range.lowerBound)
            keep.insert(range.upperBound - 1)
        }
        for i in Swift.stride(from: 0, to: sorted.count, by: stride) {
            keep.insert(i)
        }
        return keep.sorted().map { i in
            TrackPlotPoint(
                timestamp: sorted[i].timestamp,
                latitude: sorted[i].latitude,
                longitude: sorted[i].longitude,
                speed: speeds[i],
                segment: sorted[i].segment
            )
        }
    }

    /// Splits the track into runs of one speed band. Neighbouring runs share their
    /// boundary point so the line has no gaps; segments (pauses) are never joined.
    static func bandRuns(_ points: [TrackPlotPoint], bands: SpeedBands = .default) -> [BandRun] {
        var runs: [BandRun] = []
        for point in points {
            let band = bands.band(for: point.speed)
            guard var last = runs.last, last.points.last?.segment == point.segment else {
                runs.append(BandRun(band: band, points: [point]))
                continue
            }
            if last.band == band {
                last.points.append(point)
                runs[runs.count - 1] = last
            } else {
                let joint = last.points.last ?? point
                runs.append(BandRun(band: band, points: [joint, point]))
            }
        }
        return runs
    }

    /// The point closest in time to `date`.
    static func nearest(to date: Date, in points: [TrackPlotPoint]) -> TrackPlotPoint? {
        // Points are sorted by time, so binary search for the insertion index.
        var low = 0
        var high = points.count
        while low < high {
            let mid = (low + high) / 2
            if points[mid].timestamp < date { low = mid + 1 } else { high = mid }
        }
        let candidates = [low - 1, low].filter { points.indices.contains($0) }
        return candidates
            .map { points[$0] }
            .min { abs($0.timestamp.timeIntervalSince(date)) < abs($1.timestamp.timeIntervalSince(date)) }
    }
}
