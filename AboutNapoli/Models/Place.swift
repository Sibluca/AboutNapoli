import Foundation
import CoreLocation

/// A place in Naples, read from `places.json`.
struct Place: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let category: PlaceCategory
    let zone: Zone
    /// Rough length of the visit, in minutes.
    let minutes: Int
    /// One sentence for the card.
    let summary: String
    /// The story of the place (detail page and "La storia del posto" menu).
    let history: String
    let latitude: Double
    let longitude: Double
    /// Name of the image in Assets.xcassets.
    let icon: String
    /// SF Symbol used while the image is not in the assets.
    let symbol: String
    let hiddenGem: Bool
    /// Opening hours, entry, booking, accessibility, website and phone (see `PlaceInfo`).
    let info: PlaceInfo?

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var location: CLLocation {
        CLLocation(latitude: latitude, longitude: longitude)
    }

    /// "45 min", "1 ora 30"
    var durationLabel: String { DateFormatting.duration(minutes) }

    /// "Rione Sanità · 45 min"
    var subtitle: String { "\(zone.name) · \(durationLabel)" }
}
