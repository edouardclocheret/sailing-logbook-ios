import SwiftUI

/// Stats and a detailed plot, computed off the main thread from the raw track.
nonisolated struct TripDetail: Sendable {
    var stats: TrackStats
    var plot: [TrackPlotPoint]

    static let plotPointCount = 600

    static func compute(samples: [TrackSample], start: Date, end: Date, pauses: [PauseInterval]) async -> TripDetail {
        await Task.detached(priority: .userInitiated) {
            TripDetail(
                stats: TrackStatsCalculator().stats(for: samples, start: start, end: end, pauses: pauses),
                plot: TrackPlot.points(from: samples, maxPoints: plotPointCount)
            )
        }.value
    }
}

struct TripPageView: View {
    let trip: Trip
    var onDelete: () -> Void

    @AppStorage(SpeedUnit.storageKey) private var speedUnit: SpeedUnit = .knots
    @State private var detail: TripDetail?
    @State private var selectedDate: Date?
    @State private var editing = false

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                map
                VStack(alignment: .leading, spacing: 16) {
                    heading
                    if let detail {
                        TripStatGrid(stats: detail.stats, duration: trip.duration)
                        SpeedChartCard(
                            plot: detail.plot,
                            stats: detail.stats,
                            pauses: trip.pauses,
                            selectedDate: $selectedDate
                        )
                    } else {
                        ProgressView()
                            .frame(maxWidth: .infinity, minHeight: 120)
                    }
                }
                .padding(16)
            }
        }
        // Full-bleed map header under the navigation bar.
        .ignoresSafeArea(.container, edges: .top)
        .background(Color(.systemGroupedBackground))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { editing = true }
            }
        }
        .sheet(isPresented: $editing) {
            EditTripView(trip: trip, onDelete: onDelete)
        }
        .task(id: trip.endDate) {
            detail = await TripDetail.compute(
                samples: trip.samples,
                start: trip.startDate,
                end: trip.endDate ?? .now,
                pauses: trip.pauses
            )
        }
    }

    private var map: some View {
        let plot = detail?.plot ?? trip.previewTrack
        return TrackMapView(
            points: plot,
            topSpeed: topSpeedMarker(in: plot),
            highlighted: selectedDate.flatMap { TrackPlot.nearest(to: $0, in: plot) }
        )
        .frame(height: 380)
        .overlay(alignment: .bottomTrailing) {
            SpeedLegend()
                .padding(12)
        }
    }

    private func topSpeedMarker(in plot: [TrackPlotPoint]) -> (point: TrackPlotPoint, label: String)? {
        guard let stats = detail?.stats, let speed = stats.maxSpeed, let date = stats.maxSpeedDate,
              let point = TrackPlot.nearest(to: date, in: plot)
        else { return nil }
        return (point, String(localized: "Top \(speedUnit.number(speed)) \(speedUnit.symbol)"))
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: 6) {
            Eyebrow(text: trip.startDate.formatted(.dateTime.weekday(.wide).month(.wide).day()))
            Text(trip.displayTitle)
                .font(.largeTitle.bold())
            if let details = detailsLine {
                Text(details)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if let conditions = conditionsLine {
                Label(conditions, systemImage: "wind")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var detailsLine: String? {
        let crew = trip.crew.isEmpty ? nil : trip.crew.formatted(.list(type: .and, width: .narrow))
        let parts = [trip.route, trip.boatName, crew].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private var conditionsLine: String? {
        let wind = trip.windForce.map(Beaufort.label)
        let sea = trip.seaState.map { String(localized: "\($0.label) sea") }
        let parts = [wind, sea].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

private struct SpeedLegend: View {
    var body: some View {
        HStack(spacing: 6) {
            Text("Slow")
            ForEach(SpeedBand.allCases, id: \.self) { band in
                Capsule()
                    .fill(band.color)
                    .frame(width: 14, height: 4)
            }
            Text("Fast")
        }
        .font(.caption2.weight(.semibold))
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.regularMaterial, in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Track colored by speed, from slow to fast")
    }
}

private struct TripStatGrid: View {
    let stats: TrackStats
    let duration: TimeInterval

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AppStorage(SpeedUnit.storageKey) private var speedUnit: SpeedUnit = .knots
    @AppStorage(DistanceUnit.storageKey) private var distanceUnit: DistanceUnit = .nauticalMiles

    var body: some View {
        let columns = Array(
            repeating: GridItem(.flexible(), alignment: .topLeading),
            count: dynamicTypeSize.isAccessibilitySize ? 2 : 3
        )
        LazyVGrid(columns: columns, alignment: .leading, spacing: 16) {
            StatItem(
                label: String(localized: "Distance"),
                value: distanceUnit.number(stats.distance),
                unit: distanceUnit.symbol
            )
            StatItem(label: String(localized: "Duration"), value: Format.duration(duration))
            StatItem(label: String(localized: "Moving"), value: Format.duration(stats.movingTime))
            StatItem(
                label: String(localized: "Avg speed"),
                value: stats.averageSpeed.map(speedUnit.number) ?? "–",
                unit: speedUnit.symbol
            )
            StatItem(
                label: String(localized: "Top speed"),
                value: stats.maxSpeed.map(speedUnit.number) ?? "–",
                unit: speedUnit.symbol,
                color: .topSpeedText
            )
            StatItem(label: String(localized: "At anchor"), value: Format.duration(stats.timeAtAnchor))
        }
        .padding(16)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
        )
    }
}
