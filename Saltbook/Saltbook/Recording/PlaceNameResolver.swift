import CoreLocation
import Foundation
import MapKit
import SwiftData

/// Fills in start and end place names for finished trips when the network allows.
/// Offline it simply stops and tries again next time.
@MainActor
enum PlaceNameResolver {
    private enum Outcome {
        case name(String?)
        case retryLater
    }

    static func resolvePending(in context: ModelContext) async {
        let descriptor = FetchDescriptor<Trip>(
            predicate: #Predicate { $0.endDate != nil && $0.placesResolved == false }
        )
        guard let trips = try? context.fetch(descriptor) else { return }
        for trip in trips {
            guard let first = trip.previewTrack.first, let last = trip.previewTrack.last else {
                trip.placesResolved = true
                continue
            }
            // Geocoding is rate limited, so requests run one at a time.
            guard case .name(let start) = await placeName(for: first),
                  case .name(let end) = await placeName(for: last)
            else { break }
            trip.startPlaceName = start
            trip.endPlaceName = end
            trip.placesResolved = true
        }
        try? context.save()
    }

    private static func placeName(for point: TrackPlotPoint) async -> Outcome {
        let location = CLLocation(latitude: point.latitude, longitude: point.longitude)
        if #available(iOS 26, *) {
            guard let request = MKReverseGeocodingRequest(location: location) else { return .name(nil) }
            do {
                let items = try await request.mapItems
                let item = items.first
                return .name(item?.addressRepresentations?.cityName ?? item?.name)
            } catch let error as MKError where error.code == .placemarkNotFound {
                return .name(nil)
            } catch {
                return .retryLater
            }
        } else {
            do {
                let placemark = try await CLGeocoder().reverseGeocodeLocation(location).first
                return .name(
                    placemark?.locality
                        ?? placemark?.areasOfInterest?.first
                        ?? placemark?.inlandWater
                        ?? placemark?.ocean
                )
            } catch let error as CLError where error.code == .geocodeFoundNoResult {
                return .name(nil)
            } catch {
                return .retryLater
            }
        }
    }
}
