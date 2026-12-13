import Foundation
import UserNotifications

/// Schedules the local "day before" reminder.
enum ReminderScheduler {
    /// Hour of the reminder the evening before.
    static let eveningHour = 18

    /// Asks for permission (only the first time) and schedules the notification for an outing (place or event).
    /// Returns the notification's identifier, or `nil` when nothing was scheduled.
    static func scheduleReminder(title: String, key: String, visitDate: Date, now: Date = .now) async -> String? {
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted, let fireDate = reminderDate(for: visitDate, now: now) else { return nil }

        let time = DateFormatting.time(visitDate)
        let isDayBefore = !Calendar.current.isDate(fireDate, inSameDayAs: visitDate)

        let content = UNMutableNotificationContent()
        content.title = String(localized: "Pulcì ti ricorda…")
        content.body = isDayBefore
            ? String(localized: "Domani alle \(time) si va a \(title). Ti aspetto!")
            : String(localized: "Alle \(time) si va a \(title). È ora di prepararsi!")
        content.sound = .default

        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let identifier = "visit-\(key)-\(UUID().uuidString)"

        do {
            try await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
            return identifier
        } catch {
            return nil
        }
    }

    /// The day before at 18:00; if that has passed, 2 hours before the visit.
    static func reminderDate(for visit: Date, now: Date = .now) -> Date? {
        let calendar = Calendar.current
        if let dayBefore = calendar.date(byAdding: .day, value: -1, to: visit),
           let evening = calendar.date(bySettingHour: eveningHour, minute: 0, second: 0, of: dayBefore),
           evening > now {
            return evening
        }
        if let shortly = calendar.date(byAdding: .hour, value: -2, to: visit), shortly > now {
            return shortly
        }
        return nil
    }

    /// Cancels a pending reminder.
    static func cancel(_ identifier: String?) {
        guard let identifier else { return }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }
}
