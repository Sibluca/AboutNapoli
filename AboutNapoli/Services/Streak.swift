import Foundation

/// La serie: quanti giorni di fila hai finito i posti del giorno.
enum Streak {
    /// Un giorno della settimana nella card "La tua serie".
    struct WeekDay: Identifiable, Hashable {
        let date: Date
        /// "L", "M", "M", "G", "V", "S", "D"
        let letter: String
        let isDone: Bool
        let isToday: Bool

        var id: Date { date }
    }

    /// Giorni (inizio del giorno) in cui hai finito i posti.
    static func completedDays(_ decks: [DailyDeck], calendar: Calendar = .current) -> Set<Date> {
        Set(decks.filter(\.isCompleted).map { calendar.startOfDay(for: $0.day) })
    }

    /// Giorni di fila fino a oggi. Se oggi non hai ancora finito, la serie di ieri è ancora valida.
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

    /// Gli ultimi 7 giorni, da sei giorni fa a oggi: la serie si vede sempre per intero,
    /// anche quando è cominciata la settimana scorsa.
    static func week(completedDays: Set<Date>, today: Date = .now, calendar: Calendar = .current) -> [WeekDay] {
        let startOfToday = calendar.startOfDay(for: today)
        // weekday: domenica = 1, lunedì = 2, … sabato = 7. Iniziali nella lingua dell'app (D L M M G V S / S M T W T F S).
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
