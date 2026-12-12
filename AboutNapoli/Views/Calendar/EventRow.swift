import SwiftUI

/// Riga di un evento a orario fisso: giorno e ora, titolo, dove. A destra "Aggiungi" o la spunta se è già in calendario.
/// Se l'evento è in uno dei nostri posti, accanto al giorno c'è la foto del posto.
struct EventRow: View {
    let event: CityEvent
    var place: Place? = nil
    var isAdded: Bool = false
    var onAdd: (() -> Void)? = nil

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                // Caratteri grandi: in colonna. Il giorno è già scritto nei dettagli, il riquadro della data si toglie.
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
        } else if let onAdd {
            Button(String(localized: "Aggiungi"), action: onAdd)
                .font(.subheadline.weight(.semibold))
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .tint(Theme.accent)
                .accessibilityLabel(String(localized: "Aggiungi \(event.title) al calendario"))
        }
    }
}
