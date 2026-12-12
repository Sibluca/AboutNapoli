import SwiftUI

/// La serie: fiamma, "4 giorni di fila" e i giorni della settimana.
struct StreakCard: View {
    let count: Int
    let week: [Streak.WeekDay]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "flame.fill")
                    .foregroundStyle(Theme.flame)
                Text(count == 0 ? String(localized: "Inizia la tua serie oggi") : Streak.label(count))
                    .font(.headline)
                    .foregroundStyle(.primary)
            }

            HStack(spacing: 0) {
                ForEach(week) { day in
                    StreakDayDot(day: day)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
    }
}

/// Pallino del giorno: arancio con ✓ se fatto, grigio con l'iniziale se no.
private struct StreakDayDot: View {
    let day: Streak.WeekDay

    var body: some View {
        ZStack {
            if day.isDone {
                Circle().fill(Theme.flame)
                Image(systemName: "checkmark")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white)
            } else {
                Circle().fill(Theme.surface)
                Text(day.letter)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        // Sette pallini su una riga: il testo cresce fino a XL, poi resta dentro il cerchio.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .frame(width: 28, height: 28)
        .overlay {
            if day.isToday && !day.isDone {
                Circle().strokeBorder(Theme.flame, lineWidth: 1.5)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(DateFormatting.weekday(day.date)): \(day.isDone ? String(localized: "fatto") : String(localized: "non fatto"))")
    }
}

#Preview {
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: .now)
    let days = Set((0..<4).compactMap { calendar.date(byAdding: .day, value: -$0, to: today) })
    return StreakCard(count: Streak.count(completedDays: days), week: Streak.week(completedDays: days))
        .padding()
}
