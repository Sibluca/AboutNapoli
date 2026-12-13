import Foundation

/// Time slots of the "Quando ci vai?" sheet; the raw value is the hour.
enum TimeSlot: Int, CaseIterable, Identifiable {
    case morning = 10
    case afternoon = 15
    case evening = 18

    var id: Int { rawValue }
    var hour: Int { rawValue }

    var title: String {
        switch self {
        case .morning: String(localized: "Mattina")
        case .afternoon: String(localized: "Pomeriggio")
        case .evening: String(localized: "Sera")
        }
    }

    /// "15:00"
    var timeLabel: String { String(format: "%02d:00", hour) }

    /// The full date of a given day in this slot.
    func date(on day: Date, calendar: Calendar = .current) -> Date {
        calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
    }
}
