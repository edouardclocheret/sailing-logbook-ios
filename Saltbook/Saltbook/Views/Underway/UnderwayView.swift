import SwiftUI

/// The capture view while a trip records. Always dark, big type, big targets.
struct UnderwayView: View {
    let trip: Trip

    @Environment(TripRecorder.self) private var recorder
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AppStorage(SpeedUnit.storageKey) private var speedUnit: SpeedUnit = .knots
    @AppStorage(DistanceUnit.storageKey) private var distanceUnit: DistanceUnit = .nauticalMiles
    @State private var confirmingEnd = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header
                banners
                SpeedHero(
                    speed: trip.isPaused ? nil : recorder.liveSpeed,
                    maxSpeed: recorder.stats.maxSpeed,
                    isPaused: trip.isPaused,
                    unit: speedUnit
                )
                tiles
                TrackMapView(points: recorder.plot + [currentPosition].compactMap { $0 }, current: currentPosition)
                    .frame(height: 200)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color.black.ignoresSafeArea())
        .sensoryFeedback(.impact(weight: .medium), trigger: trip.isPaused)
        .confirmationDialog("End this trip?", isPresented: $confirmingEnd, titleVisibility: .visible) {
            Button("End trip", role: .destructive) { recorder.end() }
            Button("Keep sailing", role: .cancel) {}
        } message: {
            Text("Recording stops and the trip is saved to your logbook.")
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 12) {
            StatusPill(trip: trip)
            Spacer(minLength: 0)
            Button {
                if trip.isPaused { recorder.resume() } else { recorder.pause() }
            } label: {
                Image(systemName: trip.isPaused ? "play.fill" : "pause.fill")
                    .font(.title3.weight(.semibold))
                    .frame(width: 56, height: 56)
                    .background(Color(.secondarySystemBackground), in: Circle())
            }
            .accessibilityLabel(trip.isPaused ? "Resume trip" : "Pause trip")
            Button {
                confirmingEnd = true
            } label: {
                Text("End")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 22)
                    .frame(minHeight: 56)
                    .background(Color.recordingVoice, in: Capsule())
            }
            .accessibilityLabel("End trip")
        }
        .buttonStyle(.plain)
        .padding(.top, 8)
    }

    // MARK: - Banners

    @ViewBuilder
    private var banners: some View {
        if recorder.locationAuthorization == .denied {
            LocationOffBanner()
        }
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let remaining = TripLimits.remaining(fromStart: trip.startDate, at: context.date)
            if remaining <= (TripLimits.warningLeadTimes.first ?? 0) {
                Banner(
                    systemImage: "clock",
                    text: "Trip ends automatically in \(Format.duration(remaining)). Everything is saved."
                )
            }
        }
    }

    // MARK: - Tiles

    private var tiles: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            Tile(
                label: String(localized: "Distance"),
                value: distanceUnit.number(recorder.stats.distance),
                unit: distanceUnit.symbol
            )
            Tile(
                label: String(localized: "Course"),
                value: recorder.liveCourse.map(Format.course) ?? "–"
            )
            Tile(
                label: String(localized: "Avg speed"),
                value: recorder.stats.averageSpeed.map(speedUnit.number) ?? "–",
                unit: speedUnit.symbol
            )
        }
    }

    private var currentPosition: TrackPlotPoint? {
        recorder.lastFix.map {
            TrackPlotPoint(
                timestamp: $0.timestamp,
                latitude: $0.latitude,
                longitude: $0.longitude,
                speed: recorder.liveSpeed ?? 0,
                segment: $0.segment
            )
        }
    }
}

private struct StatusPill: View {
    let trip: Trip

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(trip.isPaused ? Color.secondary : Color.live)
                .frame(width: 10, height: 10)
            Text(trip.isPaused ? "Paused" : "Underway")
                .font(.headline)
            TimelineView(.periodic(from: .now, by: 1)) { context in
                Text(Format.elapsed(context.date.timeIntervalSince(trip.startDate)))
                    .font(.headline)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .padding(.horizontal, 16)
        .frame(minHeight: 44)
        .background(Color(.secondarySystemBackground), in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

private struct SpeedHero: View {
    let speed: Double?
    let maxSpeed: Double?
    let isPaused: Bool
    let unit: SpeedUnit
    @ScaledMetric(relativeTo: .largeTitle) private var size: CGFloat = 120

    var body: some View {
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(speed.map(unit.number) ?? "–")
                    .foregroundStyle(speed == nil ? .tertiary : .primary)
                    .font(.system(size: size, weight: .bold))
                    .tracking(-2)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text(unit.symbol)
                    .font(.title.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.4)

            HStack(spacing: 4) {
                Text(caption)
                if let maxSpeed {
                    Text("·")
                    Text("max \(unit.number(maxSpeed)) \(unit.symbol)")
                        .foregroundStyle(Color.topSpeedText)
                }
            }
            .font(.title3)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var caption: LocalizedStringKey {
        if isPaused { return "Paused" }
        return speed == nil ? "Waiting for GPS…" : "Speed over ground"
    }

    private var accessibilityText: String {
        var parts: [String] = []
        if let speed {
            parts.append(String(localized: "Speed over ground \(unit.formatted(speed))"))
        } else {
            parts.append(isPaused ? String(localized: "Paused") : String(localized: "Waiting for GPS"))
        }
        if let maxSpeed {
            parts.append(String(localized: "Max \(unit.formatted(maxSpeed))"))
        }
        return parts.joined(separator: ", ")
    }
}

private struct Tile: View {
    let label: String
    let value: String
    var unit: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            StatValue(value: value, unit: unit, font: .title.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

private struct Banner: View {
    let systemImage: String
    let text: LocalizedStringKey

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.subheadline.weight(.medium))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct LocationOffBanner: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Location is off, so no track is being recorded.", systemImage: "location.slash")
                .font(.subheadline.weight(.medium))
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            }
            .font(.subheadline.weight(.semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
