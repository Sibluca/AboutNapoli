import SwiftUI

/// Un mese pulito, da lunedì a domenica. Sotto i giorni con uscite compare un pallino (fino a tre).
/// Si cambia mese con le frecce o scorrendo di lato.
/// Sette colonne non possono crescere all'infinito: il testo segue Dynamic Type fino a XXXL, come nel Calendario di iOS;
/// l'agenda sotto continua a ingrandirsi e VoiceOver legge ogni giorno per intero.
struct MonthGrid: View {
    /// Primo giorno del mese mostrato.
    @Binding var month: Date
    /// Giorno scelto (inizio del giorno).
    @Binding var selectedDay: Date
    /// Colori dei pallini per giorno (inizio del giorno).
    let markers: [Date: [Color]]

    private let letters = ["L", "M", "M", "G", "V", "S", "D"]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "it_IT")
        calendar.firstWeekday = 2
        calendar.timeZone = .current
        return calendar
    }

    /// Celle del mese: vuote prima del primo giorno, poi i giorni.
    private var cells: [Date?] {
        guard let range = calendar.range(of: .day, in: .month, for: month) else { return [] }
        let weekday = calendar.component(.weekday, from: month)
        let leading = (weekday + 5) % 7
        let days = range.compactMap { calendar.date(byAdding: .day, value: $0 - 1, to: month) }
        return Array(repeating: nil, count: leading) + days
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 4) {
                Text(DateFormatting.monthTitle(month))
                    .font(.title3.bold())
                    .foregroundStyle(.primary)
                    .contentTransition(.opacity)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                arrow("chevron.left", label: "Mese precedente") { shift(-1) }
                arrow("chevron.right", label: "Mese successivo") { shift(1) }
            }

            HStack(spacing: 0) {
                ForEach(letters.indices, id: \.self) { index in
                    Text(letters[index])
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)

            LazyVGrid(columns: columns, spacing: 2) {
                ForEach(cells.indices, id: \.self) { index in
                    if let date = cells[index] {
                        DayCell(
                            date: date,
                            isSelected: calendar.isDate(date, inSameDayAs: selectedDay),
                            isToday: calendar.isDateInToday(date),
                            isPast: date < calendar.startOfDay(for: .now),
                            markers: markers[calendar.startOfDay(for: date)] ?? []
                        ) {
                            withAnimation(.snappy(duration: 0.2)) {
                                selectedDay = calendar.startOfDay(for: date)
                            }
                        }
                    } else {
                        Color.clear.frame(height: 48)
                    }
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 30)
                .onEnded { value in
                    guard abs(value.translation.width) > abs(value.translation.height) else { return }
                    shift(value.translation.width < 0 ? 1 : -1)
                }
        )
    }

    private func arrow(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.headline)
                .foregroundStyle(Theme.accent)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func shift(_ months: Int) {
        guard let next = calendar.date(byAdding: .month, value: months, to: month) else { return }
        withAnimation(.snappy) {
            month = next
            // Nel mese di oggi si torna a oggi, negli altri al primo giorno.
            if calendar.isDate(next, equalTo: .now, toGranularity: .month) {
                selectedDay = calendar.startOfDay(for: .now)
            } else {
                selectedDay = next
            }
        }
    }
}

/// Un giorno della griglia.
private struct DayCell: View {
    let date: Date
    let isSelected: Bool
    let isToday: Bool
    let isPast: Bool
    let markers: [Color]
    let action: () -> Void

    /// Il cerchio cresce con il testo ma resta dentro la colonna.
    @ScaledMetric(relativeTo: .body) private var circle: CGFloat = 38

    var body: some View {
        let side = min(circle, 46)
        Button(action: action) {
            VStack(spacing: 3) {
                Text("\(Calendar.current.component(.day, from: date))")
                    .font(.body.weight(isToday || isSelected ? .semibold : .regular))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .foregroundStyle(foreground)
                    .frame(width: side, height: side)
                    .background {
                        if isSelected {
                            Circle().fill(isToday ? Theme.accent : Color.primary)
                        }
                    }
                HStack(spacing: 3) {
                    ForEach(Array(markers.prefix(3).enumerated()), id: \.offset) { _, color in
                        Circle().fill(color).frame(width: 5, height: 5)
                    }
                }
                .frame(height: 5)
            }
            .frame(maxWidth: .infinity, minHeight: side + 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var foreground: Color {
        if isSelected { return isToday ? .white : Color(uiColor: .systemBackground) }
        if isToday { return Theme.accent }
        return isPast ? .secondary : .primary
    }

    private var accessibilityText: String {
        var text = DateFormatting.longDay(date)
        if isToday { text += ", oggi" }
        if !markers.isEmpty { text += markers.count == 1 ? ", 1 uscita" : ", \(markers.count) uscite" }
        return text
    }
}

#Preview {
    struct Wrapper: View {
        @State var month = Calendar.current.dateInterval(of: .month, for: .now)?.start ?? .now
        @State var day = Calendar.current.startOfDay(for: .now)
        var body: some View {
            MonthGrid(month: $month, selectedDay: $day, markers: [
                Calendar.current.startOfDay(for: .now.addingTimeInterval(86_400 * 2)): [Theme.accent, Theme.flame]
            ])
            .padding()
        }
    }
    return Wrapper()
}
