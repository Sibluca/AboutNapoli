import SwiftUI

/// Una tappa dell'itinerario: numero, piccola foto del posto, titolo e durata.
struct ItineraryStopRow: View {
    let number: Int
    let place: Place

    var body: some View {
        HStack(spacing: 12) {
            NumberPin(number: number)
            PlaceThumbnail(place: place, size: 40)
            VStack(alignment: .leading, spacing: 3) {
                Text(place.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                Text(String(localized: "Visita: \(place.durationLabel)"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
}

#Preview {
    if let place = PreviewData.store.places.first {
        ItineraryStopRow(number: 1, place: place)
            .padding()
    }
}
