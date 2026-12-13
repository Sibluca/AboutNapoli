import SwiftUI
import SwiftData

/// "Posti scoperti" in the Achievements: the places you have really been to, as a list (on the map they are in
/// "La tua Napoli"), with the progress and the location permission to mark them by themselves.
struct DiscoveredSection: View {
    @Environment(PlaceStore.self) private var store
    @Query(sort: \VisitedPlace.visitedAt, order: .reverse) private var visits: [VisitedPlace]

    private var visitedPlaces: [Place] {
        visits.compactMap { store.place(id: $0.placeID) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            DetailSectionTitle(text: String(localized: "Posti scoperti"), detail: String(localized: "\(visits.count) su \(store.places.count)"))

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
                                    DisclosureChevron()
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
                .cardBackground()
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
