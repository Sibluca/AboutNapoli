import Foundation
import CoreLocation
import SwiftData

/// Decides when you are "really" at a place and marks it as visited.
enum VisitTracker {
    /// Distance within which a place counts as visited.
    static let radius: CLLocationDistance = 150

    /// Checks the position and marks the places nearby. Returns the ones visited for the first time.
    static func register(_ location: CLLocation, places: [Place], context: ModelContext) -> [Place] {
        // The radius grows with the GPS uncertainty, up to 50 m.
        let tolerance = min(location.horizontalAccuracy, 50)
        let nearby = places.filter { $0.location.distance(from: location) <= radius + tolerance }
        return nearby.filter { context.markVisited(placeID: $0.id) }
    }

    /// Distance between you and a place, when the position is known.
    static func distance(to place: Place, from location: CLLocation?) -> CLLocationDistance? {
        guard let location else { return nil }
        return place.location.distance(from: location)
    }
}
