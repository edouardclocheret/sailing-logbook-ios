import SwiftData
import SwiftUI

struct StartTripView: View {
    @Environment(TripRecorder.self) private var recorder
    @Environment(\.dismiss) private var dismiss
    @Query(Self.lastTripDescriptor) private var lastTrips: [Trip]

    @State private var draft = TripDraft()
    @State private var prefilled = false
    @State private var isStarting = false

    private static var lastTripDescriptor: FetchDescriptor<Trip> {
        var descriptor = FetchDescriptor<Trip>(sortBy: [SortDescriptor(\.startDate, order: .reverse)])
        descriptor.fetchLimit = 1
        return descriptor
    }

    var body: some View {
        NavigationStack {
            Form {
                TripDetailsSections(
                    draft: $draft,
                    boatFooter: prefilled ? String(localized: "Prefilled from your last trip.") : nil
                )
            }
            .navigationTitle("New trip")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .pinnedBottomBar {
                VStack(spacing: 12) {
                    Label("GPS track is recorded. No signal needed.", systemImage: "location")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button {
                        start()
                    } label: {
                        Label("Start sailing", systemImage: "play.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(isStarting)
                }
            }
            .onAppear(perform: prefill)
        }
    }

    private func prefill() {
        guard !prefilled, let last = lastTrips.first else { return }
        draft.boatName = last.boatName ?? ""
        draft.crew = last.crew
        prefilled = !draft.boatName.isEmpty || !draft.crew.isEmpty
    }

    private func start() {
        isStarting = true
        Task {
            // The Underway screen replaces the logbook once recording starts.
            await recorder.start(draft)
            isStarting = false
        }
    }
}
