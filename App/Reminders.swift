import Foundation
import HistaclockCore
import UserNotifications

/// Local notifications only. They are rebuilt whenever the data or the settings change.
@MainActor
enum Reminders {
    nonisolated private static let key = "reminderSettings"
    private static var pending: Task<Void, Never>?

    /// UserDefaults is thread-safe, so views can read this while they are being set up.
    nonisolated static var settings: ReminderSettings {
        get {
            guard let data = UserDefaults.standard.data(forKey: key),
                  let saved = try? JSONDecoder().decode(ReminderSettings.self, from: data) else { return ReminderSettings() }
            return saved
        }
        set { UserDefaults.standard.set(try? JSONEncoder().encode(newValue), forKey: key) }
    }

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func isDenied() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    /// Runs one rebuild at a time, in order.
    @discardableResult
    static func reschedule(_ journal: Journal) -> Task<Void, Never> {
        let previous = pending
        let task = Task { @MainActor in
            await previous?.value
            await apply(journal)
        }
        pending = task
        return task
    }

    private static func apply(_ journal: Journal) async {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        let planned = ReminderPlanner.plan(journal, settings: settings, now: .now)
        for (index, reminder) in planned.enumerated() {
            let content = UNMutableNotificationContent()
            content.sound = .default
            switch reminder.kind {
            case .eatFirst(_, let name):
                let dish = name.isEmpty ? String(localized: "Unnamed dish") : name
                content.title = String(localized: "Eat this first")
                content.body = String(localized: "\(dish) is next in your fridge.")
            case .reviewFridge:
                content.title = String(localized: "Check your fridge")
                content.body = String(localized: "A tub is marked freeze or toss.")
            case .checkIn:
                content.title = String(localized: "Evening check-in")
                content.body = String(localized: "How do you feel right now?")
            }
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: "reminder-\(index)",
                                                        content: content, trigger: trigger))
        }
    }
}
