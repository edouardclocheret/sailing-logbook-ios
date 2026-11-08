import CoreLocation
import Foundation
import Observation

enum LocationAuthorization: Equatable, Sendable {
    case notDetermined, denied, authorized
}

/// Where the recorder gets GPS fixes from. Abstracted so the recorder can be tested.
@MainActor
protocol LocationSource: AnyObject {
    var authorization: LocationAuthorization { get }
    func requestAuthorization() async -> LocationAuthorization
    /// Starts location updates; they stop when the stream's consumer is cancelled.
    func updates() -> AsyncStream<TrackSample>
}

extension TrackSample {
    nonisolated init(location: CLLocation) {
        self.init(
            timestamp: location.timestamp,
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            speed: location.speed >= 0 && location.speedAccuracy >= 0 ? location.speed : nil,
            course: location.course >= 0 && location.courseAccuracy >= 0 ? location.course : nil,
            horizontalAccuracy: location.horizontalAccuracy
        )
    }
}

/// Core Location in continuous, background-capable mode. Storage density is handled
/// by `AdaptiveSampler`, so this delivers every fix.
@Observable
final class CoreLocationSource: NSObject, LocationSource {
    private(set) var authorization: LocationAuthorization

    @ObservationIgnored private let manager = CLLocationManager()
    @ObservationIgnored private var continuation: AsyncStream<TrackSample>.Continuation?
    /// Identifies the current stream, so terminating an older one doesn't stop updates.
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private var authorizationWaiters: [CheckedContinuation<LocationAuthorization, Never>] = []

    override init() {
        authorization = Self.map(manager.authorizationStatus)
        super.init()
        manager.delegate = self
        manager.activityType = .otherNavigation
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.pausesLocationUpdatesAutomatically = false
    }

    func requestAuthorization() async -> LocationAuthorization {
        guard authorization == .notDetermined else { return authorization }
        return await withCheckedContinuation { waiter in
            authorizationWaiters.append(waiter)
            manager.requestWhenInUseAuthorization()
        }
    }

    func updates() -> AsyncStream<TrackSample> {
        continuation?.finish()
        generation += 1
        let current = generation
        let (stream, continuation) = AsyncStream.makeStream(
            of: TrackSample.self,
            bufferingPolicy: .bufferingNewest(100)
        )
        // The source lives as long as the app, so holding it strongly here is fine.
        continuation.onTermination = { _ in
            Task { @MainActor in self.stopUpdates(generation: current) }
        }
        self.continuation = continuation
        // Keeps recording with the screen locked; requires the "location" background mode.
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        manager.startUpdatingLocation()
        return stream
    }

    private func stopUpdates(generation: Int) {
        guard generation == self.generation else { return }
        manager.stopUpdatingLocation()
        manager.allowsBackgroundLocationUpdates = false
        continuation = nil
    }

    nonisolated private static func map(_ status: CLAuthorizationStatus) -> LocationAuthorization {
        switch status {
        case .notDetermined: .notDetermined
        case .authorizedAlways, .authorizedWhenInUse: .authorized
        default: .denied
        }
    }
}

extension CoreLocationSource: CLLocationManagerDelegate {
    // The manager is created on the main thread, so it calls back on the main thread.
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let samples = locations.map(TrackSample.init(location:))
        MainActor.assumeIsolated {
            samples.forEach { continuation?.yield($0) }
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = Self.map(manager.authorizationStatus)
        MainActor.assumeIsolated {
            authorization = status
            guard status != .notDetermined else { return }
            authorizationWaiters.forEach { $0.resume(returning: status) }
            authorizationWaiters.removeAll()
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        // Transient errors (e.g. no fix yet) resolve themselves; Core Location keeps trying.
    }
}
