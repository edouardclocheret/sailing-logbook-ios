import Foundation
import UserNotifications

/// Local notifications ahead of the 8-hour limit and when it's reached.
@MainActor
protocol TripAlertScheduling {
    func schedule(forStart start: Date, now: Date) async
    func cancel()
}

struct NotificationTripAlerts: TripAlertScheduling {
    private static let identifiers = ["trip-limit-warning-0", "trip-limit-warning-1", "trip-limit-reached"]

    func schedule(forStart start: Date, now: Date) async {
        let center = UNUserNotificationCenter.current()
        // Not granted means no notifications; the Underway screen still shows the warning.
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return }

        var alerts: [(Date, String, String)] = TripLimits.warningLeadTimes.map { lead in
            let minutes = Int(lead / 60)
            return (
                TripLimits.autoEndDate(forStart: start).addingTimeInterval(-lead),
                String(localized: "Trip ends in \(minutes) minutes"),
                String(localized: "Saltbook stops recording 8 hours after the start. Everything is saved.")
            )
        }
        alerts.append((
            TripLimits.autoEndDate(forStart: start),
            String(localized: "Trip ended and saved"),
            String(localized: "Your trip reached 8 hours. Start a new trip to keep recording.")
        ))

        for ((date, title, body), identifier) in zip(alerts, Self.identifiers) {
            let interval = date.timeIntervalSince(now)
            guard interval > 0 else { continue }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
        }
    }

    func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: Self.identifiers)
    }
}
