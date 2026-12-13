import SwiftUI

/// A fixed-time event's row: day and time, title, where. On the right "Aggiungi", or the check mark when
/// already in the calendar. When the event is at one of our places, the place's photo sits next to the day.
struct EventRow: View {
    let event: CityEvent
    var place: Place? = nil
    var isAdded: Bool = false
    let onAdd: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                // Large text: in a column. The day is already written in the details, so the date box goes away.
                VStack(alignment: .leading, spacing: 8) {
                    details
                    status
                }
            } else {
                HStack(spacing: 12) {
                    dateBadge
                    if let place {
                        PlaceThumbnail(place: place, size: 44)
                    }
                    details
                    Spacer(minLength: 8)
                    status
                }
            }
        }
        .padding(.vertical, 4)
    }

    /// "SAB 12" in a small box.
    private var dateBadge: some View {
        VStack(spacing: 0) {
            Text(DateFormatting.weekdayShort(event.start))
                .font(.caption2.weight(.bold))
                .foregroundStyle(Theme.secondary)
            Text("\(Calendar.current.component(.day, from: event.start))")
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.primary)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .frame(width: 44, height: 44)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityHidden(true)
    }

    /// Title and "sab 12 dic · 20:00–22:00 · place".
    private var details: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(event.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
            Text([DateFormatting.eventTime(event.start, end: event.end), place?.title ?? event.address]
                    .compactMap { $0 }
                    .joined(separator: " · "))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
        }
    }

    /// The check mark when already added, otherwise the "Aggiungi" button.
    @ViewBuilder
    private var status: some View {
        if isAdded {
            if typeSize.isAccessibilitySize {
                Label(String(localized: "Già in calendario"), systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.visited)
            } else {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(Theme.visited)
                    .accessibilityLabel(String(localized: "Già in calendario"))
            }
        } else {
            Button(String(localized: "Aggiungi"), action: onAdd)
                .font(.subheadline.weight(.semibold))
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .tint(Theme.accent)
                .accessibilityLabel(String(localized: "Aggiungi \(event.title) al calendario"))
        }
    }
}
