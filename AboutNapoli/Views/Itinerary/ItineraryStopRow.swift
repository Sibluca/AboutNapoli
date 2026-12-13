import SwiftUI

/// A tour stop: number, small photo of the place, title and length of the visit.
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
            DisclosureChevron()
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
