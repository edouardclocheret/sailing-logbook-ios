import SwiftData
import SwiftUI

struct LogbookView: View {
    @Environment(TripRecorder.self) private var recorder
    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<Trip> { $0.endDate != nil }, sort: \Trip.startDate, order: .reverse)
    private var trips: [Trip]

    @State private var path: [Trip] = []
    @State private var showingStart = false
    @State private var showingSettings = false
    @State private var tripToDelete: Trip?

    var body: some View {
        NavigationStack(path: $path) {
            content
                .navigationTitle("Logbook")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showingSettings = true
                        } label: {
                            Label("Settings", systemImage: "gearshape")
                        }
                    }
                }
                .navigationDestination(for: Trip.self) { trip in
                    TripPageView(trip: trip) { delete(trip, afterPopping: true) }
                }
                .pinnedBottomBar {
                    Button {
                        showingStart = true
                    } label: {
                        Label("Start trip", systemImage: "sailboat")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
        }
        .sheet(isPresented: $showingStart) {
            StartTripView()
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView()
        }
        .confirmationDialog(
            "Delete this trip?",
            isPresented: Binding(get: { tripToDelete != nil }, set: { if !$0 { tripToDelete = nil } }),
            titleVisibility: .visible,
            presenting: tripToDelete
        ) { trip in
            Button("Delete trip", role: .destructive) { delete(trip, afterPopping: false) }
        } message: { _ in
            Text("The track and everything recorded with it are removed from this iPhone. This can't be undone.")
        }
        .onChange(of: recorder.finishedTrip, initial: true) { _, trip in
            guard let trip else { return }
            path = [trip]
            recorder.finishedTrip = nil
        }
    }

    @ViewBuilder
    private var content: some View {
        if let latest = trips.first {
            List {
                Section {
                    Button {
                        path.append(latest)
                    } label: {
                        LatestTripCard(trip: latest)
                    }
                    .buttonStyle(.plain)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                } header: {
                    Text(seasonSummary)
                }

                ForEach(monthGroups, id: \.month) { group in
                    Section {
                        ForEach(group.trips) { trip in
                            NavigationLink(value: trip) {
                                TripRow(trip: trip)
                            }
                            .swipeActions {
                                Button("Delete", systemImage: "trash", role: .destructive) {
                                    tripToDelete = trip
                                }
                            }
                        }
                    } header: {
                        Text(monthTitle(group.month))
                    }
                    .headerProminence(.increased)
                }
            }
            .listStyle(.insetGrouped)
        } else {
            ContentUnavailableView {
                Label("No trips yet", systemImage: "sailboat")
            } description: {
                Text("Tap Start trip when you cast off. Your track, speed and distance are recorded, even with no signal.")
            }
        }
    }

    private var seasonSummary: LocalizedStringKey {
        let year = Calendar.current.component(.year, from: .now)
        let count = trips.filter { Calendar.current.component(.year, from: $0.startDate) == year }.count
        return "Season \(String(year)) · ^[\(count) trip](inflect: true)"
    }

    /// Trips other than the latest, grouped by month, newest first.
    private var monthGroups: [(month: Date, trips: [Trip])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: trips.dropFirst()) { trip in
            calendar.dateInterval(of: .month, for: trip.startDate)?.start ?? trip.startDate
        }
        return grouped
            .map { (month: $0.key, trips: $0.value) }
            .sorted { $0.month > $1.month }
    }

    private func monthTitle(_ month: Date) -> String {
        let sameYear = Calendar.current.isDate(month, equalTo: .now, toGranularity: .year)
        return sameYear
            ? month.formatted(.dateTime.month(.wide))
            : month.formatted(.dateTime.month(.wide).year())
    }

    private func delete(_ trip: Trip, afterPopping: Bool) {
        guard afterPopping else {
            context.delete(trip)
            try? context.save()
            return
        }
        path.removeAll { $0 == trip }
        // Let the trip page finish animating away before its model is deleted.
        Task {
            try? await Task.sleep(for: .milliseconds(600))
            context.delete(trip)
            try? context.save()
        }
    }
}

struct LatestTripCard: View {
    let trip: Trip
    @AppStorage(SpeedUnit.storageKey) private var speedUnit: SpeedUnit = .knots
    @AppStorage(DistanceUnit.storageKey) private var distanceUnit: DistanceUnit = .nauticalMiles

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            TrackMapView(points: trip.previewTrack)
                .frame(height: 200)
                .allowsHitTesting(false)
                .overlay(alignment: .topLeading) {
                    Text("Latest")
                        .font(.footnote.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(.regularMaterial, in: Capsule())
                        .padding(12)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(trip.displayTitle)
                    .font(.title2.bold())
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                HStack(alignment: .top) {
                    StatItem(
                        label: String(localized: "Distance"),
                        value: distanceUnit.number(trip.summaryDistance ?? 0),
                        unit: distanceUnit.symbol
                    )
                    StatItem(label: String(localized: "Duration"), value: Format.duration(trip.duration))
                    StatItem(
                        label: String(localized: "Top speed"),
                        value: trip.summaryMaxSpeed.map(speedUnit.number) ?? "–",
                        unit: speedUnit.symbol
                    )
                }
                .padding(.top, 8)
            }
            .padding(16)
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens the trip")
    }

    private var subtitle: String {
        let date = trip.startDate.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        return [date, trip.route].compactMap { $0 }.joined(separator: " · ")
    }
}

struct TripRow: View {
    let trip: Trip
    @AppStorage(DistanceUnit.storageKey) private var distanceUnit: DistanceUnit = .nauticalMiles

    var body: some View {
        HStack(spacing: 14) {
            TrackThumbnail(points: trip.previewTrack)
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(trip.displayTitle)
                    .font(.headline)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    private var subtitle: String {
        [
            trip.startDate.formatted(.dateTime.month(.abbreviated).day()),
            "\(distanceUnit.number(trip.summaryDistance ?? 0)) \(distanceUnit.symbol)",
            Format.duration(trip.duration),
        ].joined(separator: " · ")
    }
}
