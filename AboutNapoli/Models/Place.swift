import Foundation
import CoreLocation

/// Un posto di Napoli, letto da `places.json`.
struct Place: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let category: PlaceCategory
    let zone: Zone
    /// Durata indicativa della visita, in minuti.
    let minutes: Int
    /// Una frase per la card.
    let summary: String
    /// La storia del luogo (scheda e menu "La storia del posto").
    let history: String
    let latitude: Double
    let longitude: Double
    /// Nome dell'immagine in Assets.xcassets.
    let icon: String
    /// SF Symbol usato finché l'immagine non è negli asset.
    let symbol: String
    let hiddenGem: Bool
    /// Orari, ingresso, prenotazione, accessibilità, sito e telefono (vedi `PlaceInfo`).
    let info: PlaceInfo?

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var location: CLLocation {
        CLLocation(latitude: latitude, longitude: longitude)
    }

    var durationLabel: String { DateFormatting.duration(minutes) }

    /// "Rione Sanità · 45 min"
    var subtitle: String { "\(zone.name) · \(durationLabel)" }
}
