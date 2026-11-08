import Foundation
import Testing
@testable import Saltbook

struct TrackPlotTests {
    let knot = TrackFactory.knot

    @Test func downsamplingKeepsSegmentEnds() {
        let first = TrackFactory.north(seconds: 999) { _ in 2.5 }
        let second = TrackFactory.north(
            seconds: 999,
            from: TrackFactory.start.addingTimeInterval(2000),
            segment: 1
        ) { _ in 2.5 }
        let points = TrackPlot.points(from: first + second, maxPoints: 100)

        #expect(points.count <= 104)
        #expect(points.first?.timestamp == first.first?.timestamp)
        #expect(points.last?.timestamp == second.last?.timestamp)
        #expect(points.contains { $0.timestamp == first.last?.timestamp })
        #expect(points.contains { $0.timestamp == second.first?.timestamp })
        #expect(points == points.sorted { $0.timestamp < $1.timestamp })
    }

    @Test func bandRunsShareJointsAndBreakAtSegments() {
        func point(_ second: Int, _ knots: Double, segment: Int = 0) -> TrackPlotPoint {
            TrackPlotPoint(
                timestamp: TrackFactory.start.addingTimeInterval(Double(second)),
                latitude: 41, longitude: -71, speed: knots * knot, segment: segment
            )
        }
        let points = [point(0, 3), point(1, 3), point(2, 5), point(3, 7), point(4, 7, segment: 1)]
        let runs = TrackPlot.bandRuns(points)

        #expect(runs.map(\.band) == [.slow, .medium, .fast, .fast])
        #expect(runs[0].points.count == 2)
        // The medium run starts where the slow run ended, so the line has no gap.
        #expect(runs[1].points.first == points[1])
        // A new segment starts a fresh run with no joint across the pause.
        #expect(runs[3].points == [points[4]])
    }

    @Test func nearestPointByTime() {
        let points = TrackPlot.points(from: TrackFactory.north(seconds: 100, interval: 10) { _ in 2 }, maxPoints: 50)
        let target = TrackFactory.start.addingTimeInterval(34)
        #expect(TrackPlot.nearest(to: target, in: points)?.timestamp == TrackFactory.start.addingTimeInterval(30))
        #expect(TrackPlot.nearest(to: .distantFuture, in: points)?.timestamp == points.last?.timestamp)
        #expect(TrackPlot.nearest(to: .now, in: []) == nil)
    }
}

struct LongGapTests {
    @Test func gapWhileAnchoredIsNotMovingTime() {
        // Sailing, then no fixes for 40 minutes at the same spot, then sailing again.
        let fiveKnots = 5 * TrackFactory.knot
        let before = TrackFactory.north(seconds: 300) { _ in fiveKnots }
        let lastLatitude = before.last?.latitude ?? 41
        let after = TrackFactory.north(
            seconds: 300,
            from: TrackFactory.start.addingTimeInterval(300 + 2400),
            latitude: lastLatitude
        ) { _ in fiveKnots }
        let stats = TrackStatsCalculator().stats(
            for: before + after,
            start: TrackFactory.start,
            end: TrackFactory.start.addingTimeInterval(3000),
            pauses: []
        )
        #expect(abs(stats.anchorTime - 2400) < 1)
        #expect(abs(stats.movingTime - 600) < 1)
        #expect(stats.anchorIntervals.count == 1)
        #expect(stats.anchorIntervals.first?.start == before.last?.timestamp)
    }
}

struct TripNamingTests {
    private func date(hour: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar.date(from: DateComponents(year: 2026, month: 11, day: 1, hour: hour)) ?? .now
    }

    @Test func defaultTitleFollowsTimeOfDay() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        #expect(TripNaming.defaultTitle(startingAt: date(hour: 9), calendar: calendar) == "Morning sail")
        #expect(TripNaming.defaultTitle(startingAt: date(hour: 14), calendar: calendar) == "Afternoon sail")
        #expect(TripNaming.defaultTitle(startingAt: date(hour: 19), calendar: calendar) == "Evening sail")
        #expect(TripNaming.defaultTitle(startingAt: date(hour: 23), calendar: calendar) == "Night sail")
    }

    @Test func route() {
        #expect(TripNaming.route(from: "Point Judith", to: "Great Salt Pond") == "Point Judith → Great Salt Pond")
        #expect(TripNaming.route(from: "Newport", to: "Newport") == "Newport")
        #expect(TripNaming.route(from: nil, to: "Newport") == "Newport")
        #expect(TripNaming.route(from: nil, to: nil) == nil)
    }

    @Test func formats() {
        #expect(Format.course(42) == "042°")
        #expect(Format.course(359.7) == "000°")
        #expect(Format.elapsed(2 * 3600 + 14 * 60 + 8) == "2:14:08")
    }
}
