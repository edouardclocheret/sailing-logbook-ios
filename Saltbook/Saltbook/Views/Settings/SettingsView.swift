import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(SpeedUnit.storageKey) private var speedUnit: SpeedUnit = .knots
    @AppStorage(DistanceUnit.storageKey) private var distanceUnit: DistanceUnit = .nauticalMiles
    @AppStorage(Appearance.storageKey) private var appearance: Appearance = .system

    var body: some View {
        NavigationStack {
            Form {
                Section("Units") {
                    Picker("Speed", selection: $speedUnit) {
                        ForEach(SpeedUnit.allCases) { Text($0.label).tag($0) }
                    }
                    Picker("Distance", selection: $distanceUnit) {
                        ForEach(DistanceUnit.allCases) { Text($0.label).tag($0) }
                    }
                }
                Section {
                    Picker("Appearance", selection: $appearance) {
                        ForEach(Appearance.allCases) { Text($0.label).tag($0) }
                    }
                } footer: {
                    Text("The Underway screen is always dark, for night sails and bright sun.")
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
