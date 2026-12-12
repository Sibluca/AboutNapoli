import SwiftUI
import CoreLocation

/// I posti vicino a te, dal più vicino: distanza in linea d'aria e minuti a piedi stimati.
/// Si apre con "Vicino a me" nella scheda Mappa; toccando un posto si apre la sua scheda.
struct NearbySheet: View {
    let places: [Place]
    let origin: CLLocation?
    let isLocating: Bool
    let isDenied: Bool
    var onOpen: (Place) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    /// Entro questa distanza un posto è "vicino": circa 20 minuti a piedi.
    static let radius: CLLocationDistance = 1_200

    /// I posti entro il raggio, o i dieci più vicini se intorno non c'è nulla.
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
                            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                        }
                        .prominentActionStyle()
                    }
                } else if origin == nil || isLocating {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text(String(localized: "Cerco dove sei…"))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let origin {
                    list(from: origin)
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
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                                    .accessibilityHidden(true)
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
        let walking = max(1, Int((meters * ItineraryPlanner.detourFactor / ItineraryPlanner.walkingMetersPerMinute).rounded()))
        let time = walking <= 45 ? String(localized: "\(walking) min a piedi") : String(localized: "lontano a piedi")
        return "\(DateFormatting.distance(meters)) · \(time) · \(place.zone.name)"
    }
}
