#if DEBUG
import Foundation
import SwiftData
import SwiftUI

/// A location source that delivers nothing; for previews and tests.
final class SilentLocationSource: LocationSource {
    var authorization: LocationAuthorization = .authorized
    func requestAuthorization() async -> LocationAuthorization { authorization }
    func updates() -> AsyncStream<TrackSample> { AsyncStream { _ in } }
}

struct SilentTripAlerts: TripAlertScheduling {
    func schedule(forStart start: Date, now: Date) async {}
    func cancel() {}
}

@MainActor
enum PreviewSupport {
    static func container(withTrips: Bool) -> ModelContainer {
        do {
            let container = try ModelContainer(
                for: Trip.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: true)
            )
            if withTrips {
                for trip in sampleTrips() {
                    container.mainContext.insert(trip)
                }
            }
            return container
        } catch {
            fatalError("Preview store failed: \(error)")
        }
    }

    static func root(withTrips: Bool) -> some View {
        let container = container(withTrips: withTrips)
        let recorder = TripRecorder(
            context: container.mainContext,
            location: SilentLocationSource(),
            alerts: SilentTripAlerts()
        )
        return ContentView()
            .environment(recorder)
            .modelContainer(container)
    }

    static func sampleTrips() -> [Trip] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        return [
            sampleTrip(
                title: "Block Island run", daysAgo: 6, from: today, hour: 10,
                hours: 4.2, start: (41.36, -71.49), heading: 200, places: ("Point Judith", "Great Salt Pond"),
                anchorAt: 0.5
            ),
            sampleTrip(
                title: "Jamestown & back", daysAgo: 19, from: today, hour: 13,
                hours: 2.6, start: (41.49, -71.33), heading: 250, places: ("Newport", "Newport")
            ),
            sampleTrip(
                title: nil, daysAgo: 26, from: today, hour: 17,
                hours: 1.9, start: (41.47, -71.36), heading: 300, places: ("Jamestown", "Jamestown")
            ),
        ]
    }

    /// A synthetic sail: a gently curving course with speeds between 3 and 8 kn.
    static func sampleSamples(
        start date: Date,
        hours: Double,
        origin: (Double, Double),
        heading: Double,
        anchorAt anchorFraction: Double? = nil
    ) -> [TrackSample] {
        let total = Int(hours * 3600)
        let step = 10
        let knot = 1852.0 / 3600
        var lat = origin.0
        var lon = origin.1
        var samples: [TrackSample] = []
        for second in stride(from: 0, through: total, by: step) {
            let progress = Double(second) / Double(total)
            var speed = (5.5 + 2.5 * sin(progress * .pi * 3)) * knot
            if let anchorFraction, abs(progress - anchorFraction) < 0.05 {
                speed = 0
            }
            let course = heading + 40 * sin(progress * .pi * 2)
            let distance = speed * Double(step)
            lat += distance * cos(course * .pi / 180) / Geo.earthRadius * 180 / .pi
            lon += distance * sin(course * .pi / 180) / (Geo.earthRadius * cos(lat * .pi / 180)) * 180 / .pi
            samples.append(TrackSample(
                timestamp: date.addingTimeInterval(Double(second)),
                latitude: lat,
                longitude: lon,
                speed: speed,
                course: speed > 0 ? course.truncatingRemainder(dividingBy: 360) : nil
            ))
        }
        return samples
    }

    private static func sampleTrip(
        title: String?, daysAgo: Int, from today: Date, hour: Int,
        hours: Double, start origin: (Double, Double), heading: Double,
        places: (String, String), anchorAt: Double? = nil
    ) -> Trip {
        let start = Calendar.current.date(byAdding: .day, value: -daysAgo, to: today)?
            .addingTimeInterval(Double(hour) * 3600) ?? today
        let trip = Trip(
            title: title,
            startDate: start,
            boatName: "Seabird · J/30",
            crew: ["Edouard", "Camille", "Jules"],
            windForce: 3,
            seaState: .slight
        )
        let samples = sampleSamples(start: start, hours: hours, origin: origin, heading: heading, anchorAt: anchorAt)
        trip.trackPoints = samples.map(TrackPoint.init)
        trip.endDate = samples.last?.timestamp
        trip.startPlaceName = places.0
        trip.endPlaceName = places.1
        trip.placesResolved = true
        trip.refreshSummary()
        return trip
    }
}
#endif
