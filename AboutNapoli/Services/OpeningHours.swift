import Foundation

/// Orari settimanali nella sintassi ridotta di OpenStreetMap usata in places.json:
/// regole separate da ";", come "Mo,We-Su 09:00-19:30; Tu off; Dec 25 off".
/// Ogni regola vale per i giorni che nomina e sostituisce le precedenti per quei giorni.
/// Si capiscono: giorni (Mo…Su, intervalli anche a cavallo della domenica), più fasce orarie
/// separate da virgole, "off", "24/7", regole senza giorni (tutti i giorni) e chiusure in date fisse ("Dec 25 off").
struct OpeningHours: Hashable {
    /// Una fascia oraria in minuti dalla mezzanotte.
    struct Span: Hashable {
        let start: Int
        let end: Int
    }

    /// Fasce per giorno: 0 = lunedì … 6 = domenica. Un giorno senza fasce è chiuso.
    private(set) var week: [[Span]] = Array(repeating: [], count: 7)
    /// Date fisse di chiusura (mese, giorno).
    private(set) var closedDates: [(month: Int, day: Int)] = []

    static func == (lhs: OpeningHours, rhs: OpeningHours) -> Bool {
        lhs.week == rhs.week && lhs.closedDates.map { "\($0.month)-\($0.day)" } == rhs.closedDates.map { "\($0.month)-\($0.day)" }
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(week)
    }

    private static let dayCodes = ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
    private static let monthCodes = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

    init?(_ text: String) {
        var understood = false
        for rawRule in text.split(separator: ";") {
            let rule = rawRule.trimmingCharacters(in: .whitespaces)
            guard !rule.isEmpty else { continue }
            if rule == "24/7" {
                week = Array(repeating: [Span(start: 0, end: 24 * 60)], count: 7)
                understood = true
                continue
            }
            let parts = rule.split(separator: " ", maxSplits: 1).map(String.init)
            // Chiusura in una data fissa: "Dec 25 off".
            if let month = Self.monthCodes.firstIndex(of: parts[0]) {
                let rest = parts.count > 1 ? parts[1].split(separator: " ") : []
                if let first = rest.first, let day = Int(first), rest.last == "off" {
                    closedDates.append((month + 1, day))
                    understood = true
                }
                continue
            }
            let days: [Int]
            let times: String
            if let parsedDays = Self.parseDays(parts[0]) {
                days = parsedDays
                times = parts.count > 1 ? parts[1] : ""
            } else {
                days = Array(0..<7)
                times = rule
            }
            if times == "off" || times == "closed" {
                for day in days { week[day] = [] }
                understood = true
            } else if let spans = Self.parseSpans(times) {
                for day in days { week[day] = spans }
                understood = true
            } else {
                return nil
            }
        }
        guard understood else { return nil }
    }

    private static func parseDays(_ text: String) -> [Int]? {
        var days: [Int] = []
        for token in text.split(separator: ",") {
            let bounds = token.split(separator: "-").map(String.init)
            guard let first = dayCodes.firstIndex(of: bounds[0]) else { return nil }
            if bounds.count == 2, let last = dayCodes.firstIndex(of: bounds[1]) {
                var day = first
                while true {
                    days.append(day)
                    if day == last { break }
                    day = (day + 1) % 7
                }
            } else if bounds.count == 1 {
                days.append(first)
            } else {
                return nil
            }
        }
        return days
    }

    private static func parseSpans(_ text: String) -> [Span]? {
        var spans: [Span] = []
        for token in text.split(separator: ",") {
            let bounds = token.trimmingCharacters(in: .whitespaces).split(separator: "-").map(String.init)
            guard bounds.count == 2, let start = minutes(bounds[0]), let end = minutes(bounds[1]), end > start else { return nil }
            spans.append(Span(start: start, end: end))
        }
        return spans.isEmpty ? nil : spans
    }

    private static func minutes(_ text: String) -> Int? {
        let parts = text.split(separator: ":")
        guard parts.count == 2, let hour = Int(parts[0]), let minute = Int(parts[1]), (0...24).contains(hour), (0..<60).contains(minute) else { return nil }
        return hour * 60 + minute
    }

    // MARK: - In italiano

    private static let shortDays = ["lun", "mar", "mer", "gio", "ven", "sab", "dom"]
    private static let longDays = ["lunedì", "martedì", "mercoledì", "giovedì", "venerdì", "sabato", "domenica"]
    private static let englishShortDays = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    private static let englishLongDays = ["Mondays", "Tuesdays", "Wednesdays", "Thursdays", "Fridays", "Saturdays", "Sundays"]
    private static let englishMonths = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

    /// "Closed on Tuesdays and on 25 December", "Closed on Saturdays and Sundays", o nil.
    private var englishClosedLine: String? {
        var items: [String] = []
        let closedDays = (0..<7).filter { week[$0].isEmpty }
        if !closedDays.isEmpty && closedDays.count < 7 {
            let names = closedDays.map { Self.englishLongDays[$0] }
            items.append(names.count == 1 ? names[0] : names.dropLast().joined(separator: ", ") + " and " + names.last!)
        }
        items += closedDates.map { "\($0.day) \(Self.englishMonths[$0.month - 1])" }
        guard !items.isEmpty else { return nil }
        let joined = items.count == 1 ? items[0] : items.dropLast().joined(separator: ", ") + " and on " + items.last!
        return "Closed on " + joined
    }

    private static let months = ["gennaio", "febbraio", "marzo", "aprile", "maggio", "giugno", "luglio", "agosto", "settembre", "ottobre", "novembre", "dicembre"]

    static func clock(_ minutes: Int) -> String {
        String(format: "%d:%02d", minutes / 60, minutes % 60)
    }

    private static func spansText(_ spans: [Span], english: Bool = false) -> String {
        let parts = spans.map { "\(clock($0.start))–\(clock($0.end))" }
        let and = english ? " and " : " e "
        return parts.count > 1 ? parts.dropLast().joined(separator: ", ") + and + parts.last! : parts[0]
    }

    /// "lun, mer–dom": i giorni consecutivi diventano un intervallo.
    private static func daysText(_ days: [Int], english: Bool = false) -> String {
        let shortDays = english ? englishShortDays : shortDays
        var runs: [[Int]] = []
        for day in days.sorted() {
            if let last = runs.last?.last, last + 1 == day {
                runs[runs.count - 1].append(day)
            } else {
                runs.append([day])
            }
        }
        return runs.map { run in
            run.count >= 3 ? "\(shortDays[run.first!])–\(shortDays[run.last!])"
                : run.map { shortDays[$0] }.joined(separator: ", ")
        }.joined(separator: ", ")
    }

    /// Una riga per ogni gruppo di giorni con gli stessi orari, per esempio
    /// ["Tutti i giorni 9:00–17:00"] oppure ["Lun–sab 10:00–17:00", "Dom 10:00–14:00"].
    var lines: [String] {
        var groups: [(spans: [Span], days: [Int])] = []
        for day in 0..<7 where !week[day].isEmpty {
            if let index = groups.firstIndex(where: { $0.spans == week[day] }) {
                groups[index].days.append(day)
            } else {
                groups.append((week[day], [day]))
            }
        }
        let english = AppLanguage.isEnglish
        return groups.map { group in
            let days = group.days.count == 7 ? (english ? "Every day" : "Tutti i giorni")
                : Self.daysText(group.days, english: english).capitalizedFirst
            return "\(days) \(Self.spansText(group.spans, english: english))"
        }
    }

    /// "Chiuso il martedì e il 25 dicembre", "Chiuso la domenica", "Chiuso sabato e domenica", o nil.
    var closedLine: String? {
        if AppLanguage.isEnglish { return englishClosedLine }
        var items: [String] = []
        let closedDays = (0..<7).filter { week[$0].isEmpty }
        if !closedDays.isEmpty && closedDays.count < 7 {
            if closedDays.count == 1 {
                let day = closedDays[0]
                items.append((day == 6 ? "la " : "il ") + Self.longDays[day])
            } else {
                let names = closedDays.map { Self.longDays[$0] }
                items.append(names.dropLast().joined(separator: ", ") + " e " + names.last!)
            }
        }
        items += closedDates.map { "il \($0.day == 1 ? "1°" : String($0.day)) \(Self.months[$0.month - 1])" }
        guard !items.isEmpty else { return nil }
        // "martedì e mercoledì, e il 25 dicembre": niente doppia "e" di fila.
        let lastSeparator = items.dropLast().contains { $0.contains(" e ") } ? ", e " : " e "
        let joined = items.count == 1 ? items[0] : items.dropLast().joined(separator: ", ") + lastSeparator + items.last!
        return "Chiuso " + joined
    }

    // MARK: - Adesso

    enum Status: Equatable {
        case open(closesAt: Int)
        case opensLater(at: Int)
        case closedNow
        case closedToday
    }

    /// Lo stato in questo momento, nell'ora di Napoli.
    func status(at date: Date = .now) -> Status {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Rome") ?? .current
        let parts = calendar.dateComponents([.weekday, .hour, .minute, .month, .day], from: date)
        guard let weekday = parts.weekday, let hour = parts.hour, let minute = parts.minute else { return .closedNow }
        if closedDates.contains(where: { $0.month == parts.month && $0.day == parts.day }) { return .closedToday }
        let day = (weekday + 5) % 7  // domenica = 1 nel calendario gregoriano
        let now = hour * 60 + minute
        let spans = week[day]
        guard !spans.isEmpty else { return .closedToday }
        if let current = spans.first(where: { $0.start <= now && now < $0.end }) { return .open(closesAt: current.end) }
        if let next = spans.first(where: { $0.start > now }) { return .opensLater(at: next.start) }
        return .closedNow
    }
}

private extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
