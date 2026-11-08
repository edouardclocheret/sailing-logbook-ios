import Foundation
import Observation
import OSLog
import SwiftData

/// The editable details of a trip, shared by the Start and Edit screens.
struct TripDraft: Equatable {
    var title = ""
    var boatName = ""
    var crew: [String] = []
    var windForce: Int?
    var seaState: SeaState?
}

/// Records the active trip: GPS fixes, pause/resume, and the 8-hour limit.
/// Every stored fix is saved right away so nothing is lost if the app is killed.
@MainActor
@Observable
final class TripRecorder {
    private(set) var activeTrip: Trip?
    /// Smoothed current speed in m/s, nil when there's no recent fix.
    private(set) var liveSpeed: Double?
    private(set) var liveCourse: Double?
    private(set) var lastFix: TrackSample?
    private(set) var stats = TrackStats()
    /// Downsampled track of the active trip for the mini map.
    private(set) var plot: [TrackPlotPoint] = []
    /// Set when a trip ends, so the UI can open its page. Cleared by the UI.
    var finishedTrip: Trip?

    var locationAuthorization: LocationAuthorization { location.authorization }

    @ObservationIgnored private let context: ModelContext
    @ObservationIgnored private let location: LocationSource
    @ObservationIgnored private let alerts: TripAlertScheduling
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let calculator = TrackStatsCalculator()
    @ObservationIgnored private var sampler = AdaptiveSampler()
    @ObservationIgnored private var samples: [TrackSample] = []
    @ObservationIgnored private var recentFixes: [TrackSample] = []
    @ObservationIgnored private var segment = 0
    @ObservationIgnored private var updatesTask: Task<Void, Never>?
    @ObservationIgnored private var limitTask: Task<Void, Never>?
    @ObservationIgnored private let logger = Logger(subsystem: "Saltbook", category: "Recorder")

    /// Fixes within this window are averaged for the live speed.
    static let liveSpeedWindow: TimeInterval = 5
    static let plotPointCount = 400

    init(
        context: ModelContext,
        location: LocationSource,
        alerts: TripAlertScheduling,
        now: @escaping () -> Date = { .now }
    ) {
        self.context = context
        self.location = location
        self.alerts = alerts
        self.now = now
    }

    // MARK: - Lifecycle

    /// Picks up a trip that was recording when the app last quit.
    func restore() {
        guard activeTrip == nil else { return }
        let descriptor = FetchDescriptor<Trip>(
            predicate: #Predicate { $0.endDate == nil },
            sortBy: [SortDescriptor(\.startDate, order: .reverse)]
        )
        guard let open = try? context.fetch(descriptor), let latest = open.first else { return }
        // Only one trip can record at a time; close any stragglers at their last fix.
        for stale in open.dropFirst() {
            let end = stale.samples.last?.timestamp ?? stale.startDate
            finalize(stale, at: min(end, TripLimits.autoEndDate(forStart: stale.startDate)))
        }

        let current = now()
        if TripLimits.hasReachedLimit(start: latest.startDate, at: current) {
            finalize(latest, at: TripLimits.autoEndDate(forStart: latest.startDate))
            finishedTrip = latest
            save()
            return
        }

        activeTrip = latest
        samples = latest.samples
        // Same segment: a relaunch isn't a pause, so the gap still counts as sailing.
        segment = samples.last?.segment ?? 0
        sampler = AdaptiveSampler()
        refreshLiveStats(at: current)
        scheduleLimit(for: latest)
        if !latest.isPaused {
            startUpdates()
        }
        save()
    }

    func start(_ draft: TripDraft) async {
        guard activeTrip == nil else { return }
        _ = await location.requestAuthorization()

        let trip = Trip(
            title: draft.title.trimmedNonEmpty,
            startDate: now(),
            boatName: draft.boatName.trimmedNonEmpty,
            crew: draft.crew,
            windForce: draft.windForce,
            seaState: draft.seaState
        )
        context.insert(trip)
        save()

        activeTrip = trip
        samples = []
        recentFixes = []
        segment = 0
        sampler = AdaptiveSampler()
        stats = TrackStats()
        plot = []
        liveSpeed = nil
        liveCourse = nil
        lastFix = nil

        startUpdates()
        scheduleLimit(for: trip)
        await alerts.schedule(forStart: trip.startDate, now: now())
    }

    func pause() {
        guard let trip = activeTrip, !trip.isPaused else { return }
        trip.pauses.append(PauseInterval(start: now(), end: nil))
        stopUpdates()
        liveSpeed = nil
        liveCourse = nil
        save()
    }

    func resume() {
        guard let trip = activeTrip, trip.isPaused else { return }
        let current = now()
        if TripLimits.hasReachedLimit(start: trip.startDate, at: current) {
            end()
            return
        }
        trip.pauses[trip.pauses.count - 1].end = current
        segment += 1
        recentFixes = []
        startUpdates()
        save()
    }

    func end() {
        guard let trip = activeTrip else { return }
        let date = min(now(), TripLimits.autoEndDate(forStart: trip.startDate))
        finish(trip, at: date)
    }

    /// Ends the trip if it has run past the limit, e.g. after the app was suspended
    /// while paused. Call when the app becomes active.
    func checkLimit() {
        guard let trip = activeTrip, TripLimits.hasReachedLimit(start: trip.startDate, at: now()) else { return }
        finish(trip, at: TripLimits.autoEndDate(forStart: trip.startDate))
    }

    // MARK: - Fixes

    func handle(_ fix: TrackSample) {
        guard let trip = activeTrip, !trip.isPaused else { return }
        let current = now()
        if TripLimits.hasReachedLimit(start: trip.startDate, at: current) {
            finish(trip, at: TripLimits.autoEndDate(forStart: trip.startDate))
            return
        }

        var fix = fix
        fix.segment = segment
        guard fix.horizontalAccuracy >= 0, fix.horizontalAccuracy <= calculator.maxAccuracy else { return }
        lastFix = fix
        updateLiveValues(with: fix)

        guard sampler.shouldKeep(fix) else { return }
        samples.append(fix)
        let point = TrackPoint(fix)
        context.insert(point)
        point.trip = trip
        save()
        refreshLiveStats(at: current)
    }

    private func updateLiveValues(with fix: TrackSample) {
        recentFixes.append(fix)
        recentFixes.removeAll { fix.timestamp.timeIntervalSince($0.timestamp) > Self.liveSpeedWindow }
        let speeds = SpeedSmoother.effectiveSpeeds(recentFixes)
        liveSpeed = speeds.isEmpty ? nil : speeds.reduce(0, +) / Double(speeds.count)
        // Course is meaningless when barely moving, so keep the last good one.
        if let course = fix.course, (fix.speed ?? 0) >= 0.5 {
            liveCourse = course
        }
    }

    private func refreshLiveStats(at date: Date) {
        guard let trip = activeTrip else { return }
        stats = calculator.stats(for: samples, start: trip.startDate, end: date, pauses: trip.pauses)
        plot = TrackPlot.points(from: samples, maxPoints: Self.plotPointCount)
    }

    // MARK: - Private

    private func startUpdates() {
        updatesTask?.cancel()
        let stream = location.updates()
        updatesTask = Task { [weak self] in
            for await fix in stream {
                self?.handle(fix)
            }
        }
    }

    private func stopUpdates() {
        updatesTask?.cancel()
        updatesTask = nil
    }

    private func scheduleLimit(for trip: Trip) {
        limitTask?.cancel()
        let deadline = TripLimits.autoEndDate(forStart: trip.startDate)
        let wait = max(0, deadline.timeIntervalSince(now()))
        limitTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(wait))
            guard !Task.isCancelled, let self, let trip = self.activeTrip else { return }
            self.finish(trip, at: deadline)
        }
    }

    private func finish(_ trip: Trip, at date: Date) {
        stopUpdates()
        limitTask?.cancel()
        limitTask = nil
        finalize(trip, at: date)
        alerts.cancel()
        save()

        activeTrip = nil
        samples = []
        recentFixes = []
        liveSpeed = nil
        liveCourse = nil
        lastFix = nil
        finishedTrip = trip
    }

    private func finalize(_ trip: Trip, at date: Date) {
        if let last = trip.pauses.indices.last, trip.pauses[last].end == nil {
            trip.pauses[last].end = max(date, trip.pauses[last].start)
        }
        trip.endDate = date
        trip.refreshSummary()
    }

    private func save() {
        do {
            try context.save()
        } catch {
            logger.error("Saving the trip failed: \(error.localizedDescription)")
        }
    }
}

extension String {
    /// The trimmed string, or nil when it's empty.
    var trimmedNonEmpty: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
