import Foundation
import SwiftData
import Testing
@testable import Saltbook

@MainActor
final class TestClock {
    var now = TrackFactory.start
}

@MainActor
struct TripRecorderTests {
    let container: ModelContainer
    let clock = TestClock()
    let recorder: TripRecorder

    init() throws {
        container = try ModelContainer(
            for: Trip.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let clock = clock
        recorder = TripRecorder(
            context: container.mainContext,
            location: SilentLocationSource(),
            alerts: SilentTripAlerts(),
            now: { clock.now }
        )
    }

    /// Feeds one fix per second at 5 kn from `from` to `to` seconds after the start.
    private func sail(from: Int, to: Int) {
        let fixes = TrackFactory.north(
            seconds: to - from,
            from: TrackFactory.start.addingTimeInterval(Double(from))
        ) { _ in 5 * TrackFactory.knot }
        for fix in fixes {
            clock.now = fix.timestamp
            recorder.handle(fix)
        }
    }

    @Test func startPauseResumeEnd() async throws {
        var draft = TripDraft()
        draft.title = "  "
        draft.boatName = "Seabird"
        await recorder.start(draft)
        let trip = try #require(recorder.activeTrip)
        #expect(trip.title == nil)
        #expect(trip.boatName == "Seabird")

        sail(from: 0, to: 120)
        clock.now = TrackFactory.start.addingTimeInterval(120)
        recorder.pause()
        #expect(trip.isPaused)

        // Fixes that arrive while paused are ignored.
        let stored = trip.trackPoints.count
        sail(from: 130, to: 140)
        #expect(trip.trackPoints.count == stored)

        clock.now = TrackFactory.start.addingTimeInterval(600)
        recorder.resume()
        sail(from: 600, to: 720)
        recorder.end()

        #expect(recorder.activeTrip == nil)
        #expect(recorder.finishedTrip == trip)
        #expect(trip.endDate == TrackFactory.start.addingTimeInterval(720))
        #expect(trip.pauses == [PauseInterval(
            start: TrackFactory.start.addingTimeInterval(120),
            end: TrackFactory.start.addingTimeInterval(600)
        )])
        #expect(Set(trip.trackPoints.map(\.segment)) == [0, 1])
        #expect(!trip.previewTrack.isEmpty)
        // About 4 minutes at 5 kn; the jump across the pause isn't counted.
        let distance = try #require(trip.summaryDistance)
        #expect(abs(distance - 240 * 5 * TrackFactory.knot) < 40)
    }

    @Test func adaptiveSamplingStoresFewerPointsOnASteadyCourse() async {
        await recorder.start(TripDraft())
        sail(from: 0, to: 300)
        #expect(recorder.activeTrip?.trackPoints.count == 11)
        #expect(recorder.liveSpeed.map { abs($0 - 5 * TrackFactory.knot) < 0.01 } == true)
    }

    @Test func autoEndsAtEightHours() async throws {
        await recorder.start(TripDraft())
        let trip = try #require(recorder.activeTrip)
        sail(from: 0, to: 10)

        clock.now = TrackFactory.start.addingTimeInterval(TripLimits.maxDuration + 30)
        recorder.handle(TrackSample(timestamp: clock.now, latitude: 41.1, longitude: -71, speed: 2))

        #expect(recorder.activeTrip == nil)
        #expect(trip.endDate == TripLimits.autoEndDate(forStart: TrackFactory.start))
    }

    @Test func restoreEndsAnOverdueTripAtTheLimit() throws {
        let context = container.mainContext
        let trip = Trip(startDate: TrackFactory.start)
        trip.pauses = [PauseInterval(start: TrackFactory.start.addingTimeInterval(3600), end: nil)]
        context.insert(trip)
        try context.save()

        clock.now = TrackFactory.start.addingTimeInterval(9 * 3600)
        recorder.restore()

        let limit = TripLimits.autoEndDate(forStart: TrackFactory.start)
        #expect(recorder.activeTrip == nil)
        #expect(trip.endDate == limit)
        #expect(trip.pauses.first?.end == limit)
        #expect(recorder.finishedTrip == trip)
    }

    @Test func restoreResumesARecentTrip() throws {
        let context = container.mainContext
        let trip = Trip(startDate: TrackFactory.start)
        context.insert(trip)
        try context.save()

        clock.now = TrackFactory.start.addingTimeInterval(3600)
        recorder.restore()
        #expect(recorder.activeTrip == trip)
    }
}
