import SwiftUI
import CoreLocation

/// The places near you, closest first: straight-line distance and estimated walking minutes.
/// It opens with "Vicino a me" in the Mappa tab; tapping a place opens its detail page.
struct NearbySheet: View {
    let places: [Place]
    /// Your position; `nil` while it is being located.
    let origin: CLLocation?
    let isDenied: Bool
    var onOpen: (Place) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    /// Within this distance a place is "near": about 20 minutes on foot.
    static let radius: CLLocationDistance = 1_200

    /// The places within the radius, or the ten closest when there is nothing around.
    static func nearby(_ places: [Place], from origin: CLLocation) -> [Place] {
        let sorted = places.sorted { $0.location.distance(from: origin) < $1.location.distance(from: origin) }
        let close = sorted.filter { $0.location.distance(from: origin) <= radius }
        return close.isEmpty ? Array(sorted.prefix(10)) : Array(close.prefix(40))
    }

    var body: some View {
        NavigationStack {
            Group {
                if isDenied {
                    ContentUnavailableView {
                        Label(String(localized: "Posizione non disponibile"), systemImage: "location.slash")
                    } description: {
                        Text(String(localized: "Per vedere i posti vicino a te, permetti ad About Napoli di usare la posizione mentre usi l'app."))
                    } actions: {
                        Button(String(localized: "Apri Impostazioni")) {
                            openURL.openSettings()
                        }
                        .prominentActionStyle()
                    }
                } else if let origin {
                    list(from: origin)
                } else {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text(String(localized: "Cerco dove sei…"))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .navigationTitle(String(localized: "Vicino a te"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Fine")) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackgroundInteraction(.enabled(upThrough: .medium))
    }

    /// The list of places, with a footer that says how near they are.
    private func list(from origin: CLLocation) -> some View {
        let farthest = places.last.map { $0.location.distance(from: origin) } ?? 0
        return List {
            Group {
                Section {
                    ForEach(places) { place in
                        Button {
                            onOpen(place)
                        } label: {
                            HStack(spacing: 12) {
                                PlaceThumbnail(place: place, size: 44)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(place.title)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                        .lineLimit(2)
                                    Text(detail(for: place, from: origin))
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 4)
                                DisclosureChevron()
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                } footer: {
                    Text(farthest > Self.radius
                         ? String(localized: "Qui intorno non ci sono posti a piedi: questi sono i più vicini.")
                         : String(localized: "I posti a circa 20 minuti a piedi da te. I tempi sono stime in linea d'aria."))
                }
            }
            .listRowBackground(Theme.raised)
        }
        .themedList()
        .listStyle(.insetGrouped)
    }

    /// "350 m · 5 min a piedi · Centro storico"
    private func detail(for place: Place, from origin: CLLocation) -> String {
        let meters = place.location.distance(from: origin)
        if meters < 40 { return String(localized: "Sei qui · \(place.zone.name)") }
        let walking = ItineraryPlanner.walkingMinutes(meters: meters)
        let time = walking <= 45 ? String(localized: "\(walking) min a piedi") : String(localized: "lontano a piedi")
        return "\(DateFormatting.distance(meters)) · \(time) · \(place.zone.name)"
    }
}
