import Foundation
import SwiftData

/// Un posto in cui sei stato davvero, rilevato dalla posizione del telefono (`VisitTracker`).
@Model
final class VisitedPlace {
    @Attribute(.unique) var placeID: String
    var visitedAt: Date

    init(placeID: String, visitedAt: Date = .now) {
        self.placeID = placeID
        self.visitedAt = visitedAt
    }
}
