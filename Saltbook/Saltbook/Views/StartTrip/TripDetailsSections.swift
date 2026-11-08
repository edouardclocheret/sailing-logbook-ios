import SwiftUI

/// Title, boat, crew and conditions. Used by New trip and Edit trip.
struct TripDetailsSections: View {
    @Binding var draft: TripDraft
    var boatFooter: String?

    var body: some View {
        Section("Title") {
            TextField("Optional, add it later", text: $draft.title)
        }

        Section {
            HStack(spacing: 12) {
                IconTile(systemImage: "sailboat", color: .navy)
                TextField("Boat name", text: $draft.boatName)
                    .accessibilityLabel("Boat")
            }
            CrewRow(crew: $draft.crew)
        } header: {
            Text("Boat & crew")
        } footer: {
            if let boatFooter {
                Text(boatFooter)
            }
        }

        Section("Conditions · optional") {
            WindPicker(force: $draft.windForce)
            SeaStatePicker(seaState: $draft.seaState)
        }
    }
}

private struct WindPicker: View {
    @Binding var force: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Wind")
                    .font(.headline)
                Spacer()
                if let force {
                    Text(Beaufort.label(force))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    ClearButton(label: "Clear wind") { self.force = nil }
                }
            }
            Picker("Wind force", selection: $force) {
                ForEach(Beaufort.forces, id: \.self) { value in
                    Text(Beaufort.shortLabel(value))
                        .accessibilityLabel(Beaufort.label(value))
                        .tag(Optional(value))
                }
            }
            .pickerStyle(.segmented)
        }
        .padding(.vertical, 4)
    }
}

private struct SeaStatePicker: View {
    @Binding var seaState: SeaState?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Sea state")
                    .font(.headline)
                Spacer()
                if seaState != nil {
                    ClearButton(label: "Clear sea state") { seaState = nil }
                }
            }
            Picker("Sea state", selection: $seaState) {
                ForEach(SeaState.allCases) { state in
                    Text(state.label).tag(Optional(state))
                }
            }
            .pickerStyle(.segmented)
        }
        .padding(.vertical, 4)
    }
}

private struct ClearButton: View {
    let label: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark.circle.fill")
                .foregroundStyle(.tertiary)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(label)
    }
}

private struct CrewRow: View {
    @Binding var crew: [String]
    @State private var addingMember = false
    @State private var newName = ""

    var body: some View {
        HStack(spacing: 12) {
            IconTile(systemImage: "person.2.fill", color: .live)
            Text("Crew")
            Spacer(minLength: 8)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: -6) {
                    ForEach(Array(crew.enumerated()), id: \.offset) { index, name in
                        Menu {
                            Button("Remove \(name)", systemImage: "minus.circle", role: .destructive) {
                                crew.remove(at: index)
                            }
                        } label: {
                            CrewAvatar(name: name)
                        }
                        .accessibilityLabel(name)
                        .accessibilityHint("Shows an option to remove this crew member")
                    }
                }
            }
            .fixedSize(horizontal: crew.count < 5, vertical: false)
            Button {
                newName = ""
                addingMember = true
            } label: {
                Image(systemName: "plus")
                    .font(.body.weight(.semibold))
                    .frame(width: 34, height: 34)
                    .background(Color(.tertiarySystemFill), in: Circle())
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Add crew member")
        }
        .alert("Add crew member", isPresented: $addingMember) {
            TextField("Name", text: $newName)
                .textContentType(.name)
            Button("Cancel", role: .cancel) {}
            Button("Add") {
                if let name = newName.trimmedNonEmpty {
                    crew.append(name)
                }
            }
        }
    }
}

private struct CrewAvatar: View {
    let name: String

    var body: some View {
        Text(initials)
            .font(.footnote.weight(.bold))
            .foregroundStyle(Color.navy)
            .frame(width: 34, height: 34)
            .background(Color.accentTint, in: Circle())
            .overlay(Circle().stroke(Color(.secondarySystemGroupedBackground), lineWidth: 2))
    }

    private var initials: String {
        let letters = name.split(separator: " ").prefix(2).compactMap(\.first)
        return String(letters).uppercased()
    }
}
