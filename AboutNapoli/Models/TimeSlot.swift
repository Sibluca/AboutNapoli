import Foundation

/// Fasce orarie del foglio "Quando ci vai?".
enum TimeSlot: Int, CaseIterable, Identifiable {
    case mattina = 10
    case pomeriggio = 15
    case sera = 18

    var id: Int { rawValue }
    var hour: Int { rawValue }

    var title: String {
        switch self {
        case .mattina: String(localized: "Mattina")
        case .pomeriggio: String(localized: "Pomeriggio")
        case .sera: String(localized: "Sera")
        }
    }

    var timeLabel: String { String(format: "%02d:00", hour) }

    /// Data completa per un certo giorno in questa fascia.
    func date(on day: Date, calendar: Calendar = .current) -> Date {
        calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
    }
}
