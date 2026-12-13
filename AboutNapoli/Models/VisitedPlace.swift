import Foundation
import SwiftData

/// A place you have really been to, detected from the phone's position (`VisitTracker`).
@Model
final class VisitedPlace {
    @Attribute(.unique) var placeID: String
    var visitedAt: Date

    init(placeID: String, visitedAt: Date = .now) {
        self.placeID = placeID
        self.visitedAt = visitedAt
    }
}
