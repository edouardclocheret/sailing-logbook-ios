import Foundation
import Testing
@testable import Saltbook

/// Builds synthetic tracks heading due north, where haversine distance is exact.
enum TrackFactory {
    static let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
    static let knot = 1852.0 / 3600

    /// One sample per `interval` seconds; `speedAt` returns m/s for a given second.
    static func north(
        seconds: Int,
        interval: Int = 1,
        from startTime: Date = start,
        latitude: Double = 41.0,
        segment: Int = 0,
        speedAt: (Int) -> Double
    ) -> [TrackSample] {
        var samples: [TrackSample] = []
        var lat = latitude
        var previous = 0
        for second in stride(from: 0, through: seconds, by: interval) {
            let speed = speedAt(second)
            lat += speed * Double(second - previous) / Geo.earthRadius * 180 / .pi
            previous = second
            samples.append(TrackSample(
                timestamp: startTime.addingTimeInterval(Double(second)),
                latitude: lat,
                longitude: -71.0,
                speed: speed,
                course: 0,
                segment: segment
            ))
        }
        return samples
    }
}

struct GeoTests {
    @Test func oneMinuteOfLatitudeIsAboutOneNauticalMile() {
        let d = Geo.distance(latitude1: 41, longitude1: -71, latitude2: 41 + 1.0 / 60, longitude2: -71)
        #expect(abs(d - 1853.2) < 1)
    }

    @Test(arguments: [(350.0, 10.0, 20.0), (10.0, 350.0, 20.0), (0.0, 180.0, 180.0), (90.0, 90.0, 0.0), (720.0, 45.0, 45.0)])
    func angleDifference(a: Double, b: Double, expected: Double) {
        #expect(abs(Geo.angleDifference(a, b) - expected) < 1e-9)
    }
}

struct SpeedSmootherTests {
    @Test func singleSpikeIsDamped() {
        let samples = TrackFactory.north(seconds: 60) { $0 == 30 ? 10 : 2.5 }
        let smoothed = SpeedSmoother.smoothedSpeeds(samples)
        #expect(smoothed[30] < 3.3)
        #expect(abs(smoothed[0] - 2.5) < 1e-9)
    }

    @Test func missingSpeedIsDerivedFromPositions() {
        var samples = TrackFactory.north(seconds: 10) { _ in 3 }
        samples[5].speed = nil
        #expect(abs(SpeedSmoother.effectiveSpeeds(samples)[5] - 3) < 0.01)
    }

    @Test func firstSampleWithoutSpeedUsesTheNextFix() {
        var samples = TrackFactory.north(seconds: 5) { _ in 3 }
        for i in samples.indices { samples[i].speed = nil }
        let speeds = SpeedSmoother.effectiveSpeeds(samples)
        #expect(speeds.allSatisfy { abs($0 - 3) < 0.01 })
    }

    @Test func windowDoesNotCrossSegments() {
        let first = TrackFactory.north(seconds: 10) { _ in 1 }
        let second = TrackFactory.north(
            seconds: 10,
            from: TrackFactory.start.addingTimeInterval(11),
            segment: 1
        ) { _ in 5 }
        let smoothed = SpeedSmoother.smoothedSpeeds(first + second)
        #expect(abs(smoothed[10] - 1) < 1e-9)
        #expect(abs(smoothed[11] - 5) < 1e-9)
    }
}

struct TrackStatsTests {
    let calculator = TrackStatsCalculator()
    let fiveKnots = 5 * TrackFactory.knot

    @Test func steadyCourse() {
        let samples = TrackFactory.north(seconds: 600) { _ in fiveKnots }
        let end = TrackFactory.start.addingTimeInterval(600)
        let stats = calculator.stats(for: samples, start: TrackFactory.start, end: end, pauses: [])

        #expect(abs(stats.distance - fiveKnots * 600) < 0.5)
        #expect(stats.duration == 600)
        #expect(stats.movingTime == 600)
        #expect(stats.anchorTime == 0)
        #expect(abs((stats.averageSpeed ?? 0) - fiveKnots) < 0.001)
        #expect(abs((stats.maxSpeed ?? 0) - fiveKnots) < 1e-9)
        #expect(stats.timeInBands[.medium] == 600)
    }

    @Test func singleFixSpikeIsNotMaxSpeed() {
        let samples = TrackFactory.north(seconds: 300) { $0 == 150 ? 15 * TrackFactory.knot : fiveKnots }
        let stats = calculator.stats(for: samples, start: TrackFactory.start, end: samples[300].timestamp, pauses: [])
        #expect(abs((stats.maxSpeed ?? 0) - fiveKnots) < 1e-9)
    }

    @Test func sustainedBurstIsMaxSpeed() throws {
        let fast = 8 * TrackFactory.knot
        let samples = TrackFactory.north(seconds: 300) { (100...110).contains($0) ? fast : fiveKnots }
        let stats = calculator.stats(for: samples, start: TrackFactory.start, end: samples[300].timestamp, pauses: [])
        #expect(abs((stats.maxSpeed ?? 0) - fast) < 1e-9)
        let date = try #require(stats.maxSpeedDate)
        #expect((100...110).contains(Int(date.timeIntervalSince(TrackFactory.start))))
    }

    @Test func longStopCountsAsAnchorAndShortStopAsMoving() {
        // Anchored for 10 minutes at 600–1200 s, stalled for 1 minute at 1400–1460 s.
        let samples = TrackFactory.north(seconds: 1800) { second in
            (600..<1200).contains(second) || (1400..<1460).contains(second) ? 0 : fiveKnots
        }
        let stats = calculator.stats(
            for: samples,
            start: TrackFactory.start,
            end: TrackFactory.start.addingTimeInterval(1800),
            pauses: []
        )
        // Smoothing blurs each stop edge by a few seconds.
        #expect(abs(stats.anchorTime - 600) <= 10)
        #expect(abs(stats.movingTime - 1200) <= 10)
        #expect(stats.movingTime + stats.anchorTime == 1800)
        #expect(stats.timeAtAnchor == stats.anchorTime)
    }

    @Test func pauseIsExcludedAndSegmentsAreNotJoined() {
        let first = TrackFactory.north(seconds: 600) { _ in fiveKnots }
        let resume = TrackFactory.start.addingTimeInterval(1800)
        // The boat moved during the pause; that jump must not count as distance.
        let second = TrackFactory.north(seconds: 600, from: resume, latitude: 41.5, segment: 1) { _ in fiveKnots }
        let pause = PauseInterval(start: TrackFactory.start.addingTimeInterval(600), end: resume)
        let end = resume.addingTimeInterval(600)
        let stats = calculator.stats(for: first + second, start: TrackFactory.start, end: end, pauses: [pause])

        #expect(stats.duration == 2400)
        #expect(stats.pausedTime == 1200)
        #expect(stats.timeAtAnchor == 1200)
        #expect(stats.movingTime == 1200)
        #expect(abs(stats.distance - fiveKnots * 1200) < 1)
    }

    @Test func openPauseRunsToEnd() {
        let pause = PauseInterval(start: TrackFactory.start.addingTimeInterval(100), end: nil)
        let stats = calculator.stats(
            for: [],
            start: TrackFactory.start,
            end: TrackFactory.start.addingTimeInterval(400),
            pauses: [pause]
        )
        #expect(stats.pausedTime == 300)
        #expect(stats.maxSpeed == nil)
        #expect(stats.averageSpeed == nil)
    }

    @Test func inaccurateFixesAreIgnored() {
        var samples = TrackFactory.north(seconds: 60) { _ in fiveKnots }
        samples[30].latitude += 0.01
        samples[30].horizontalAccuracy = 200
        let stats = calculator.stats(for: samples, start: TrackFactory.start, end: samples[60].timestamp, pauses: [])
        #expect(abs(stats.distance - fiveKnots * 60) < 0.5)
    }

    @Test func speedBands() {
        let samples = TrackFactory.north(seconds: 900) { second in
            switch second {
            case ..<300: 3 * TrackFactory.knot
            case ..<600: 5 * TrackFactory.knot
            default: 7 * TrackFactory.knot
            }
        }
        let stats = calculator.stats(for: samples, start: TrackFactory.start, end: samples[900].timestamp, pauses: [])
        for band in SpeedBand.allCases {
            #expect(abs((stats.timeInBands[band] ?? 0) - 300) <= 10)
        }
    }
}

struct AdaptiveSamplerTests {
    @Test func steadyCourseKeepsOneFixEveryMaxInterval() {
        var sampler = AdaptiveSampler()
        let samples = TrackFactory.north(seconds: 120) { _ in 2.5 }
        let kept = samples.filter { sampler.shouldKeep($0) }
        #expect(kept.count == 5)
    }

    /// Feeds fixes as (seconds after start, speed, course, accuracy, segment) and returns the decisions.
    private func decisions(_ fixes: [(Double, Double?, Double?, Double, Int)]) -> [Bool] {
        var sampler = AdaptiveSampler()
        return fixes.map { t, speed, course, accuracy, segment in
            sampler.shouldKeep(TrackSample(
                timestamp: TrackFactory.start + t,
                latitude: 41,
                longitude: -71,
                speed: speed,
                course: course,
                horizontalAccuracy: accuracy,
                segment: segment
            ))
        }
    }

    @Test func turnAndSpeedChangeAreKept() {
        let kept = decisions([
            (0, 2.5, 0, 5, 0),
            (3, 2.5, 5, 5, 0),   // small turn
            (6, 2.5, 12, 5, 0),  // 12° from the last kept fix
            (9, 3.0, 12, 5, 0),  // speed change
            (10, 4.0, 12, 5, 0), // too soon after the previous fix
        ])
        #expect(kept == [true, false, true, true, false])
    }

    @Test func courseIsIgnoredWhenStopped() {
        #expect(decisions([(0, 0.1, 0, 5, 0), (5, 0.1, 170, 5, 0)]) == [true, false])
    }

    @Test func inaccurateFixIsDroppedAndNewSegmentIsKept() {
        let kept = decisions([
            (0, nil, nil, 100, 0),
            (0, nil, nil, -1, 0),
            (0, 2, nil, 5, 0),
            (2, 2, nil, 5, 1),
        ])
        #expect(kept == [false, false, true, true])
    }
}

struct TripLimitsTests {
    let start = TrackFactory.start

    @Test func limitIsEightHoursFromStart() {
        #expect(TripLimits.autoEndDate(forStart: start) == start.addingTimeInterval(28_800))
        #expect(TripLimits.remaining(fromStart: start, at: start.addingTimeInterval(3600)) == 25_200)
        #expect(!TripLimits.hasReachedLimit(start: start, at: start.addingTimeInterval(28_799)))
        #expect(TripLimits.hasReachedLimit(start: start, at: start.addingTimeInterval(28_800)))
        #expect(TripLimits.remaining(fromStart: start, at: start.addingTimeInterval(40_000)) == 0)
    }

    @Test func warningsAreThirtyAndFiveMinutesBefore() {
        #expect(TripLimits.warningDates(forStart: start) == [
            start.addingTimeInterval(28_800 - 1800),
            start.addingTimeInterval(28_800 - 300),
        ])
    }
}

struct UnitsTests {
    @Test func speedConversion() {
        #expect(abs(SpeedUnit.knots.value(fromMetersPerSecond: 1852.0 / 3600) - 1) < 1e-5)
        #expect(abs(SpeedUnit.kilometersPerHour.value(fromMetersPerSecond: 1) - 3.6) < 1e-5)
    }

    @Test func distanceConversion() {
        #expect(abs(DistanceUnit.nauticalMiles.value(fromMeters: 1852) - 1) < 1e-9)
        #expect(abs(DistanceUnit.kilometers.value(fromMeters: 1500) - 1.5) < 1e-9)
    }
}
