import Foundation
import SwiftData

/// What you did with a card: "Mi piace" or "Passo". Used to learn your tastes.
@Model
final class SwipeRecord {
    @Attribute(.unique) var placeID: String
    var liked: Bool
    var date: Date

    init(placeID: String, liked: Bool, date: Date = .now) {
        self.placeID = placeID
        self.liked = liked
        self.date = date
    }
}

/// Lookups and small updates shared by several screens.
extension ModelContext {
    /// Records (or updates) the choice made on a place.
    func recordSwipe(placeID: String, liked: Bool) {
        if let existing = swipeRecord(placeID: placeID) {
            existing.liked = liked
            existing.date = .now
        } else {
            insert(SwipeRecord(placeID: placeID, liked: liked))
        }
    }

    /// The choice made on a place, if any.
    func swipeRecord(placeID: String) -> SwipeRecord? {
        try? fetch(FetchDescriptor<SwipeRecord>(predicate: #Predicate { $0.placeID == placeID })).first
    }

    /// The place among the saved ones, if it is there.
    func savedPlace(id placeID: String) -> SavedPlace? {
        try? fetch(FetchDescriptor<SavedPlace>(predicate: #Predicate { $0.placeID == placeID })).first
    }

    /// The fixed-time event in the app's calendar, if it was added.
    func scheduledEvent(id eventID: String) -> ScheduledEvent? {
        try? fetch(FetchDescriptor<ScheduledEvent>(predicate: #Predicate { $0.eventID == eventID })).first
    }

    /// Saves the place, unless it is already saved.
    func savePlace(id placeID: String) {
        if savedPlace(id: placeID) == nil {
            insert(SavedPlace(placeID: placeID))
        }
    }

    /// Marks the place as visited. Returns `true` for a new visit.
    @discardableResult
    func markVisited(placeID: String) -> Bool {
        let descriptor = FetchDescriptor<VisitedPlace>(predicate: #Predicate { $0.placeID == placeID })
        guard ((try? fetchCount(descriptor)) ?? 0) == 0 else { return false }
        insert(VisitedPlace(placeID: placeID))
        return true
    }
}
