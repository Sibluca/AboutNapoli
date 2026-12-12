import SwiftUI
import SwiftData

/// "Posti scoperti" nei Traguardi: i posti in cui sei stato davvero, in elenco (sulla mappa stanno in "La tua Napoli"),
/// con l'avanzamento e il permesso della posizione per segnarli da soli.
struct DiscoveredSection: View {
    @Environment(PlaceStore.self) private var store
    @Query(sort: \VisitedPlace.visitedAt, order: .reverse) private var visits: [VisitedPlace]

    private var visitedPlaces: [Place] {
        visits.compactMap { store.place(id: $0.placeID) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                DetailSectionTitle(text: String(localized: "Posti scoperti"))
                Spacer()
                Text(String(localized: "\(visits.count) su \(store.places.count)"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            LocationPermissionCard()

            if visits.isEmpty {
                Text(String(localized: "Ancora nessuna visita. Quando sarai in uno dei posti lo segno da solo con la posizione del telefono: comparirà qui e colorerà la sua zona sulla mappa."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ProgressView(value: Double(visitedPlaces.count), total: Double(max(store.places.count, 1)))
                    .tint(Theme.accent)
                    .accessibilityLabel(String(localized: "\(visitedPlaces.count) posti scoperti su \(store.places.count)"))

                VStack(spacing: 0) {
                    ForEach(visits) { visit in
                        if let place = store.place(id: visit.placeID) {
                            NavigationLink(value: AppRoute.place(id: place.id)) {
                                PlaceRow(place: place, detail: .visited(visit.visitedAt)) {
                                    Image(systemName: "chevron.right")
                                        .font(.footnote.weight(.semibold))
                                        .foregroundStyle(.tertiary)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            if visit.id != visits.last?.id {
                                Divider().padding(.leading, 52)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
            }
        }
    }
}

#Preview {
    NavigationStack {
        ScrollView {
            DiscoveredSection()
                .padding()
        }
        .background(Theme.background)
    }
    .previewEnvironment()
}
