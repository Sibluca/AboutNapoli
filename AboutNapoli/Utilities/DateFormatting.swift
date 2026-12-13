import Foundation

/// The date formats used in the app, in the app's language (Italian or English, see `AppLanguage`).
/// The same patterns work in both languages: "giovedì 10 dicembre" / "Thursday 10 December".
enum DateFormatting {
    /// `date` with a `DateFormatter` pattern, in the app's language.
    private static func string(_ date: Date, _ format: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = AppLanguage.locale
        formatter.dateFormat = format
        return formatter.string(from: date)
    }

    /// "Buongiorno" / "Buon pomeriggio" / "Buonasera"
    static func greeting(now: Date = .now) -> String {
        switch Calendar.current.component(.hour, from: now) {
        case 5..<13: String(localized: "Buongiorno")
        case 13..<18: String(localized: "Buon pomeriggio")
        default: String(localized: "Buonasera")
        }
    }

    /// "45 min", "1 ora", "1 ora 30", "2 ore"
    static func duration(_ minutes: Int) -> String {
        let hours = minutes / 60
        let rest = minutes % 60
        switch (hours, rest) {
        case (0, _): return "\(minutes) min"
        case (1, 0): return String(localized: "1 ora")
        case (1, _): return String(localized: "1 ora \(rest)")
        case (_, 0): return String(localized: "\(hours) ore")
        default: return String(localized: "\(hours) ore \(rest)")
        }
    }

    /// "350 m", "1,2 km"
    static func distance(_ meters: Double) -> String {
        if meters < 1_000 {
            return "\(Int((meters / 10).rounded()) * 10) m"
        }
        let km = (meters / 100).rounded() / 10
        let text = String(format: "%.1f km", km)
        return AppLanguage.isEnglish ? text : text.replacingOccurrences(of: ".", with: ",")
    }

    /// "3 dic"
    static func shortDay(_ date: Date) -> String {
        string(date, "d MMM")
    }

    /// "Sabato 5 dicembre"
    static func longDay(_ date: Date) -> String {
        string(date, "EEEE d MMMM").capitalizedFirstLetter
    }

    /// "oggi", "ieri", "sabato 5 dicembre"
    static func relativeDay(_ date: Date, now: Date = .now) -> String {
        let calendar = Calendar.current
        if calendar.isDate(date, inSameDayAs: now) { return String(localized: "oggi") }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) {
            return String(localized: "ieri")
        }
        return string(date, "EEEE d MMMM")
    }

    /// Title of a day in "In programma": "Oggi · giovedì 10 dicembre", "Domani · venerdì 11 dicembre",
    /// "Mercoledì 16 dicembre".
    static func agendaDay(_ date: Date) -> String {
        let calendar = Calendar.current
        let long = string(date, "EEEE d MMMM")
        if calendar.isDateInToday(date) { return String(localized: "Oggi · \(long)") }
        if calendar.isDateInTomorrow(date) { return String(localized: "Domani · \(long)") }
        return long.capitalizedFirstLetter
    }

    /// "Dicembre 2026"
    static func monthTitle(_ date: Date) -> String {
        string(date, "LLLL yyyy").capitalizedFirstLetter
    }

    /// "SAB"
    static func weekdayShort(_ date: Date) -> String {
        string(date, "EEE").uppercased()
    }

    /// "sab 12 dic · 20:00–22:00" or "sab 12 dic · 20:00"
    static func eventTime(_ start: Date, end: Date?) -> String {
        let day = string(start, "EEE d MMM")
        guard let end, Calendar.current.isDate(start, inSameDayAs: end) else {
            return "\(day) · \(time(start))"
        }
        return "\(day) · \(time(start))–\(time(end))"
    }

    /// "lunedì", "martedì"…
    static func weekday(_ date: Date) -> String {
        string(date, "EEEE")
    }

    /// "15:00"
    static func time(_ date: Date) -> String {
        string(date, "HH:mm")
    }

    /// Day chip: "Oggi", "Domani", "Sab 5"
    static func dayChip(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return String(localized: "Oggi") }
        if calendar.isDateInTomorrow(date) { return String(localized: "Domani") }
        return string(date, "EEE d").capitalizedFirstLetter
    }

    /// Outing line: "sab 5 dic · 15:00"
    static func scheduled(_ date: Date) -> String {
        eventTime(date, end: nil)
    }

    /// Toast: "domani, 15:00" / "sab 5, 10:00"
    static func toast(_ date: Date) -> String {
        let calendar = Calendar.current
        let day: String
        if calendar.isDateInToday(date) {
            day = String(localized: "oggi")
        } else if calendar.isDateInTomorrow(date) {
            day = String(localized: "domani")
        } else {
            day = string(date, "EEE d")
        }
        return "\(day), \(time(date))"
    }
}

extension String {
    /// "sabato" → "Sabato".
    var capitalizedFirstLetter: String {
        prefix(1).uppercased() + dropFirst()
    }
}
