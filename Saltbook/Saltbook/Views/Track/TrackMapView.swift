import MapKit
import SwiftUI

extension TrackPlotPoint {
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

/// A plain map with the speed-colored track. Without tiles (offline) the track
/// still draws on the blank map background.
struct TrackMapView: View {
    let points: [TrackPlotPoint]
    /// Marks the top-speed moment with a callout.
    var topSpeed: (point: TrackPlotPoint, label: String)?
    /// The point picked on the speed chart.
    var highlighted: TrackPlotPoint?
    /// The boat's position while recording; replaces the end marker.
    var current: TrackPlotPoint?
    var showsEndpoints = true

    private let runs: [BandRun]
    @State private var position: MapCameraPosition = .automatic

    init(
        points: [TrackPlotPoint],
        topSpeed: (point: TrackPlotPoint, label: String)? = nil,
        highlighted: TrackPlotPoint? = nil,
        current: TrackPlotPoint? = nil,
        showsEndpoints: Bool = true
    ) {
        self.points = points
        self.topSpeed = topSpeed
        self.highlighted = highlighted
        self.current = current
        self.showsEndpoints = showsEndpoints
        self.runs = TrackPlot.bandRuns(points)
        _position = State(initialValue: Self.initialPosition(for: points))
    }

    /// Fits the track, but never zooms in closer than about a kilometer across,
    /// so a trip that barely moved still shows some surroundings.
    private static func initialPosition(for points: [TrackPlotPoint]) -> MapCameraPosition {
        let minimumSpan = 1000.0
        guard let first = points.first else { return .automatic }
        let lats = points.map(\.latitude)
        let lons = points.map(\.longitude)
        let height = Geo.distance(
            latitude1: lats.min() ?? first.latitude, longitude1: first.longitude,
            latitude2: lats.max() ?? first.latitude, longitude2: first.longitude
        )
        let width = Geo.distance(
            latitude1: first.latitude, longitude1: lons.min() ?? first.longitude,
            latitude2: first.latitude, longitude2: lons.max() ?? first.longitude
        )
        guard max(height, width) < minimumSpan else { return .automatic }
        let center = CLLocationCoordinate2D(
            latitude: ((lats.min() ?? 0) + (lats.max() ?? 0)) / 2,
            longitude: ((lons.min() ?? 0) + (lons.max() ?? 0)) / 2
        )
        return .region(MKCoordinateRegion(center: center, latitudinalMeters: minimumSpan, longitudinalMeters: minimumSpan))
    }

    var body: some View {
        Map(position: $position, interactionModes: []) {
            ForEach(runs.indices, id: \.self) { index in
                MapPolyline(coordinates: runs[index].points.map(\.coordinate))
                    .stroke(
                        runs[index].band.color,
                        style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
                    )
            }

            if showsEndpoints, let start = points.first {
                Annotation("Start", coordinate: start.coordinate, anchor: .center) {
                    Circle()
                        .fill(.white)
                        .stroke(.black, lineWidth: 2.5)
                        .frame(width: 14, height: 14)
                }
                .annotationTitles(.hidden)
            }
            if let current {
                Annotation("Boat", coordinate: current.coordinate, anchor: .center) {
                    Circle()
                        .fill(Color.accentColor)
                        .stroke(.white, lineWidth: 3)
                        .frame(width: 18, height: 18)
                }
                .annotationTitles(.hidden)
            } else if showsEndpoints, let end = points.last, points.count > 1 {
                Annotation("End", coordinate: end.coordinate, anchor: .center) {
                    Circle()
                        .fill(.black)
                        .stroke(.white, lineWidth: 2)
                        .frame(width: 14, height: 14)
                }
                .annotationTitles(.hidden)
            }
            if let topSpeed {
                Annotation("Top speed", coordinate: topSpeed.point.coordinate, anchor: .bottom) {
                    VStack(spacing: 2) {
                        Text(topSpeed.label)
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(.black.opacity(0.85), in: Capsule())
                        Circle()
                            .fill(Color.speedFast)
                            .stroke(.white, lineWidth: 2)
                            .frame(width: 12, height: 12)
                    }
                }
                .annotationTitles(.hidden)
            }
            if let highlighted {
                Annotation("Selected", coordinate: highlighted.coordinate, anchor: .center) {
                    Circle()
                        .fill(Color.accentColor)
                        .stroke(.white, lineWidth: 3)
                        .frame(width: 16, height: 16)
                }
                .annotationTitles(.hidden)
            }
        }
        .mapStyle(.standard(elevation: .flat, pointsOfInterest: .excludingAll))
        .onChange(of: points.count) {
            // The live track grows; refit once it outgrows the minimum span.
            position = Self.initialPosition(for: points)
        }
        .background(Color.mapWater)
        .accessibilityElement()
        .accessibilityLabel("Map of the track")
    }
}

/// A small drawing of the track on a water background, for list rows. Needs no map tiles.
struct TrackThumbnail: View {
    let points: [TrackPlotPoint]
    var lineWidth: CGFloat = 3

    var body: some View {
        Canvas { context, size in
            guard let projection = Projection(points: points, size: size, inset: lineWidth * 2) else { return }
            for run in TrackPlot.bandRuns(points) {
                var path = Path()
                path.addLines(run.points.map(projection.point(for:)))
                context.stroke(
                    path,
                    with: .color(run.band.color),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
                )
            }
        }
        .background(Color.mapWater)
        .accessibilityHidden(true)
    }

    /// Fits the track into the view, keeping its shape (longitude scaled by latitude).
    private struct Projection {
        let minX: Double
        let maxY: Double
        let scale: Double
        let offset: CGPoint
        let lonScale: Double

        init?(points: [TrackPlotPoint], size: CGSize, inset: CGFloat) {
            guard let first = points.first else { return nil }
            let midLat = points.map(\.latitude).reduce(0, +) / Double(points.count)
            let lonScale = cos(midLat * .pi / 180)
            self.lonScale = lonScale
            let xs = points.map { $0.longitude * lonScale }
            let ys = points.map(\.latitude)
            let minX = xs.min() ?? first.longitude
            let maxX = xs.max() ?? first.longitude
            let minY = ys.min() ?? first.latitude
            let maxY = ys.max() ?? first.latitude
            let width = max(maxX - minX, 1e-6)
            let height = max(maxY - minY, 1e-6)
            let available = CGSize(width: size.width - inset * 2, height: size.height - inset * 2)
            scale = min(available.width / width, available.height / height)
            self.minX = minX
            self.maxY = maxY
            offset = CGPoint(
                x: inset + (available.width - width * scale) / 2,
                y: inset + (available.height - height * scale) / 2
            )
        }

        func point(for point: TrackPlotPoint) -> CGPoint {
            CGPoint(
                x: offset.x + (point.longitude * lonScale - minX) * scale,
                y: offset.y + (maxY - point.latitude) * scale
            )
        }
    }
}
