import Foundation

/// Weekly opening hours in the reduced OpenStreetMap syntax used in places.json:
/// rules separated by ";", such as "Mo,We-Su 09:00-19:30; Tu off; Dec 25 off".
/// Each rule applies to the days it names and replaces the earlier rules for those days.
/// Understood: days (Mo…Su, ranges also across Sunday), several time spans separated by commas,
/// "off", "24/7", rules without days (every day) and closures on fixed dates ("Dec 25 off").
struct OpeningHours {
    /// A time span in minutes from midnight.
    struct Span: Equatable {
        let start: Int
        let end: Int
    }

    /// Spans per day: 0 = Monday … 6 = Sunday. A day without spans is closed.
    private(set) var week: [[Span]] = Array(repeating: [], count: 7)
    /// Fixed closing dates (month, day).
    private(set) var closedDates: [(month: Int, day: Int)] = []

    private static let dayCodes = ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
    private static let monthCodes = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

    /// Parses the text; `nil` when a rule is not understood.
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
            // Closed on a fixed date: "Dec 25 off".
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

    /// "Mo,We-Su" → [0, 2, 3, 4, 5, 6]; `nil` when it is not a list of days.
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

    /// "09:00-13:00,15:00-19:00" → two spans; `nil` when not understood.
    private static func parseSpans(_ text: String) -> [Span]? {
        var spans: [Span] = []
        for token in text.split(separator: ",") {
            let bounds = token.trimmingCharacters(in: .whitespaces).split(separator: "-").map(String.init)
            guard bounds.count == 2, let start = minutes(bounds[0]), let end = minutes(bounds[1]), end > start else { return nil }
            spans.append(Span(start: start, end: end))
        }
        return spans.isEmpty ? nil : spans
    }

    /// "09:30" → 570.
    private static func minutes(_ text: String) -> Int? {
        let parts = text.split(separator: ":")
        guard parts.count == 2, let hour = Int(parts[0]), let minute = Int(parts[1]), (0...24).contains(hour), (0..<60).contains(minute) else { return nil }
        return hour * 60 + minute
    }

    // MARK: - Text, in the app's language (the Italian words below are the Italian output)

    private static let shortDays = ["lun", "mar", "mer", "gio", "ven", "sab", "dom"]
    private static let longDays = ["lunedì", "martedì", "mercoledì", "giovedì", "venerdì", "sabato", "domenica"]
    private static let months = ["gennaio", "febbraio", "marzo", "aprile", "maggio", "giugno", "luglio", "agosto", "settembre", "ottobre", "novembre", "dicembre"]
    private static let englishShortDays = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    private static let englishLongDays = ["Mondays", "Tuesdays", "Wednesdays", "Thursdays", "Fridays", "Saturdays", "Sundays"]
    private static let englishMonths = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

    /// "9:30" for 570 minutes.
    static func clock(_ minutes: Int) -> String {
        String(format: "%d:%02d", minutes / 60, minutes % 60)
    }

    /// "a, b and c": commas between the items and `last` before the final one.
    private static func list(_ items: [String], last: String) -> String {
        items.count > 1 ? items.dropLast().joined(separator: ", ") + last + items[items.count - 1] : items.first ?? ""
    }

    /// "9:00–13:00 e 15:00–19:00"
    private static func spansText(_ spans: [Span], english: Bool) -> String {
        list(spans.map { "\(clock($0.start))–\(clock($0.end))" }, last: english ? " and " : " e ")
    }

    /// "lun, mer–dom": three or more consecutive days become a range.
    private static func daysText(_ days: [Int], english: Bool) -> String {
        let names = english ? englishShortDays : shortDays
        var runs: [[Int]] = []
        for day in days.sorted() {
            if let last = runs.last?.last, last + 1 == day {
                runs[runs.count - 1].append(day)
            } else {
                runs.append([day])
            }
        }
        return runs.map { run in
            run.count >= 3 ? "\(names[run[0]])–\(names[run[run.count - 1]])" : run.map { names[$0] }.joined(separator: ", ")
        }.joined(separator: ", ")
    }

    /// One line per group of days with the same hours, for example
    /// ["Tutti i giorni 9:00–17:00"] or ["Lun–sab 10:00–17:00", "Dom 10:00–14:00"].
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
                : Self.daysText(group.days, english: english).capitalizedFirstLetter
            return "\(days) \(Self.spansText(group.spans, english: english))"
        }
    }

    /// "Chiuso il martedì e il 25 dicembre", "Chiuso sabato e domenica" / "Closed on Tuesdays and on 25 December", or nil.
    var closedLine: String? {
        let english = AppLanguage.isEnglish
        let closedDays = (0..<7).filter { week[$0].isEmpty }
        var items: [String] = []
        if !closedDays.isEmpty && closedDays.count < 7 {
            if english {
                items.append(Self.list(closedDays.map { Self.englishLongDays[$0] }, last: " and "))
            } else if closedDays.count == 1 {
                let day = closedDays[0]
                items.append((day == 6 ? "la " : "il ") + Self.longDays[day])
            } else {
                items.append(Self.list(closedDays.map { Self.longDays[$0] }, last: " e "))
            }
        }
        items += closedDates.map { date in
            english ? "\(date.day) \(Self.englishMonths[date.month - 1])"
                : "il \(date.day == 1 ? "1°" : String(date.day)) \(Self.months[date.month - 1])"
        }
        guard !items.isEmpty else { return nil }
        if english { return "Closed on " + Self.list(items, last: " and on ") }
        // "martedì e mercoledì, e il 25 dicembre": never two "e" in a row.
        let last = items.dropLast().contains { $0.contains(" e ") } ? ", e " : " e "
        return "Chiuso " + Self.list(items, last: last)
    }

    // MARK: - Now

    /// Whether the place is open at a given moment.
    enum Status {
        case open(closesAt: Int)
        case opensLater(at: Int)
        case closedNow
        case closedToday
    }

    /// The status at this moment, in Naples time.
    func status(at date: Date = .now) -> Status {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Rome") ?? .current
        let parts = calendar.dateComponents([.weekday, .hour, .minute, .month, .day], from: date)
        guard let weekday = parts.weekday, let hour = parts.hour, let minute = parts.minute else { return .closedNow }
        if closedDates.contains(where: { $0.month == parts.month && $0.day == parts.day }) { return .closedToday }
        let day = (weekday + 5) % 7  // Sunday is 1 in the Gregorian calendar
        let now = hour * 60 + minute
        let spans = week[day]
        guard !spans.isEmpty else { return .closedToday }
        if let current = spans.first(where: { $0.start <= now && now < $0.end }) { return .open(closesAt: current.end) }
        if let next = spans.first(where: { $0.start > now }) { return .opensLater(at: next.start) }
        return .closedNow
    }
}
