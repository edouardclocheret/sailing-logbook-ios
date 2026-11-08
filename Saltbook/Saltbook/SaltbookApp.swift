//
//  SaltbookApp.swift
//  Saltbook
//
//  Created by Edouard Clocheret on 07/11/2026.
//

import SwiftData
import SwiftUI

@main
struct SaltbookApp: App {
    private let container: ModelContainer
    @State private var recorder: TripRecorder

    init() {
        // UI tests run against a throwaway store, optionally filled with sample trips.
        let arguments = ProcessInfo.processInfo.arguments
        let inMemory = arguments.contains("-uiTesting") || arguments.contains("-sampleData")
        let container: ModelContainer
        do {
            container = try ModelContainer(
                for: Trip.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: inMemory)
            )
        } catch {
            // Falling back to a temporary store would silently lose trips, so stop here.
            fatalError("Couldn't open the trip store: \(error)")
        }
        #if DEBUG
        if arguments.contains("-sampleData") {
            PreviewSupport.sampleTrips().forEach(container.mainContext.insert)
        }
        #endif
        self.container = container
        _recorder = State(initialValue: TripRecorder(
            context: container.mainContext,
            location: CoreLocationSource(),
            alerts: NotificationTripAlerts()
        ))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(recorder)
        }
        .modelContainer(container)
    }
}
