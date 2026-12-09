import SwiftUI

/// Riquadro "Pulcì ti propone: Mezza giornata alla Sanità".
struct ItineraryCard: View {
    let itinerary: Itinerary

    var body: some View {
        HStack(spacing: 12) {
            // Pulcì che esulta: ha preparato un giro per te.
            PulciMascot(pose: .celebrate)
                .frame(width: 48, height: 48)

            VStack(alignment: .leading, spacing: 6) {
                Text(itinerary.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                Text(itinerary.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                HStack(spacing: -8) {
                    ForEach(itinerary.stops.prefix(6)) { place in
                        PlaceThumbnail(place: place, size: 26)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(Theme.raised, lineWidth: 2)
                            )
                    }
                }
            }

            Spacer(minLength: 4)

            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(14)
        .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    let places = PreviewData.store.places.filter { $0.zone == .sanita }
    if let itinerary = ItineraryPlanner.itineraries(for: Array(places.prefix(4))).first {
        ItineraryCard(itinerary: itinerary)
            .padding()
    }
}
