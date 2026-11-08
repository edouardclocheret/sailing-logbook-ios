//
//  ContentView.swift
//  Saltbook
//
//  Created by Edouard Clocheret on 07/11/2026.
//

import SwiftData
import SwiftUI

/// Shows the Underway screen while a trip records, the logbook otherwise.
struct ContentView: View {
    @Environment(TripRecorder.self) private var recorder
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(Appearance.storageKey) private var appearance: Appearance = .system

    var body: some View {
        Group {
            if let trip = recorder.activeTrip {
                UnderwayView(trip: trip)
                    .transition(.move(edge: .bottom))
            } else {
                LogbookView()
            }
        }
        .animation(.default, value: recorder.activeTrip == nil)
        .onChange(of: interfaceStyle, initial: true) { _, style in
            applyToWindows(style)
        }
        .sensoryFeedback(trigger: recorder.activeTrip == nil) { _, ended in
            ended ? .stop : .start
        }
        .task {
            recorder.restore()
            await PlaceNameResolver.resolvePending(in: context)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                recorder.checkLimit()
            }
        }
        .onChange(of: recorder.activeTrip == nil) { _, ended in
            guard ended else { return }
            Task { await PlaceNameResolver.resolvePending(in: context) }
        }
    }

    /// The capture view is always dark (sunlight contrast, night sails).
    private var interfaceStyle: UIUserInterfaceStyle {
        recorder.activeTrip == nil ? appearance.interfaceStyle : .dark
    }

    /// Set on the window rather than with `preferredColorScheme`, so sheets that are
    /// already open (like Settings) switch immediately, including back to System.
    private func applyToWindows(_ style: UIUserInterfaceStyle) {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        for window in scenes.flatMap(\.windows) {
            window.overrideUserInterfaceStyle = style
        }
    }
}

#if DEBUG
#Preview("Logbook") {
    PreviewSupport.root(withTrips: true)
}

#Preview("Empty") {
    PreviewSupport.root(withTrips: false)
}
#endif
