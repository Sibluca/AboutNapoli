import Foundation
import UserNotifications

/// Programma il promemoria locale "il giorno prima".
enum ReminderScheduler {
    /// Ora del promemoria la sera prima.
    static let eveningHour = 18

    /// Chiede il permesso (solo la prima volta) e programma la notifica.
    /// Restituisce l'identificativo della notifica, o `nil` se non è stata programmata.
    static func scheduleReminder(for place: Place, visitDate: Date, now: Date = .now) async -> String? {
        await scheduleReminder(title: place.title, key: place.id, visitDate: visitDate, now: now)
    }

    /// Promemoria per qualsiasi uscita (posto o evento).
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

    /// Il giorno prima alle 18:00; se è già passato, 2 ore prima della visita.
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

    static func cancel(_ identifier: String?) {
        guard let identifier else { return }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }
}
