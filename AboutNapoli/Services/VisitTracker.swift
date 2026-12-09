import Foundation
import CoreLocation
import SwiftData

/// Decide quando sei "davvero" in un posto e lo segna come visitato.
enum VisitTracker {
    /// Distanza entro cui un posto conta come visitato.
    static let radius: CLLocationDistance = 150

    /// Controlla la posizione e segna i posti vicini. Restituisce quelli visitati per la prima volta.
    static func register(_ location: CLLocation, places: [Place], context: ModelContext) -> [Place] {
        let tolerance = min(location.horizontalAccuracy, 50)
        let nearby = places.filter { $0.location.distance(from: location) <= radius + tolerance }
        return nearby.filter { context.markVisited(placeID: $0.id) }
    }

    /// Distanza tra te e un posto, se la posizione è nota.
    static func distance(to place: Place, from location: CLLocation?) -> CLLocationDistance? {
        guard let location else { return nil }
        return place.location.distance(from: location)
    }

    static func isNearby(_ place: Place, location: CLLocation?) -> Bool {
        guard let distance = distance(to: place, from: location) else { return false }
        return distance <= radius + 50
    }
}
