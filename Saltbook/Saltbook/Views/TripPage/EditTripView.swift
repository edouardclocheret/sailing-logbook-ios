import SwiftData
import SwiftUI

struct EditTripView: View {
    let trip: Trip
    var onDelete: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var draft = TripDraft()
    @State private var confirmingDelete = false

    var body: some View {
        NavigationStack {
            Form {
                TripDetailsSections(draft: $draft)
                Section {
                    Button("Delete trip", role: .destructive) {
                        confirmingDelete = true
                    }
                }
            }
            .navigationTitle("Edit trip")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        trip.apply(draft)
                        try? context.save()
                        dismiss()
                    }
                }
            }
            .confirmationDialog("Delete this trip?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Delete trip", role: .destructive) {
                    dismiss()
                    onDelete()
                }
            } message: {
                Text("The track and everything recorded with it are removed from this iPhone. This can't be undone.")
            }
            .onAppear { draft = trip.draft }
        }
    }
}
