import Foundation

/// The streak: how many days in a row you finished the day's places.
enum Streak {
    /// A day of the week in the streak card.
    struct WeekDay: Identifiable {
        let date: Date
        /// "L", "M", "M", "G", "V", "S", "D"
        let letter: String
        let isDone: Bool
        let isToday: Bool

        var id: Date { date }
    }

    /// The days (start of day) on which you finished the places.
    static func completedDays(_ decks: [DailyDeck], calendar: Calendar = .current) -> Set<Date> {
        Set(decks.filter(\.isCompleted).map { calendar.startOfDay(for: $0.day) })
    }

    /// Days in a row up to today. If you have not finished today yet, yesterday's streak still counts.
    static func count(completedDays: Set<Date>, today: Date = .now, calendar: Calendar = .current) -> Int {
        var day = calendar.startOfDay(for: today)
        if !completedDays.contains(day) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day) else { return 0 }
            day = yesterday
        }
        var count = 0
        while completedDays.contains(day) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }

    /// The last 7 days, from six days ago to today: the streak is always shown whole,
    /// even when it started last week.
    static func week(completedDays: Set<Date>, today: Date = .now, calendar: Calendar = .current) -> [WeekDay] {
        let startOfToday = calendar.startOfDay(for: today)
        // weekday: Sunday = 1, Monday = 2, … Saturday = 7. Initials in the app's language (D L M M G V S / S M T W T F S).
        var symbols = Calendar(identifier: .gregorian)
        symbols.locale = AppLanguage.locale
        let letters = symbols.veryShortStandaloneWeekdaySymbols
        return (0..<7).reversed().compactMap { back in
            guard let date = calendar.date(byAdding: .day, value: -back, to: startOfToday) else { return nil }
            let day = calendar.startOfDay(for: date)
            let letter = letters[(calendar.component(.weekday, from: day) - 1) % 7]
            return WeekDay(date: day, letter: letter, isDone: completedDays.contains(day), isToday: day == startOfToday)
        }
    }

    /// "1 giorno di fila", "4 giorni di fila"
    static func label(_ count: Int) -> String {
        count == 1 ? String(localized: "1 giorno di fila") : String(localized: "\(count) giorni di fila")
    }
}
