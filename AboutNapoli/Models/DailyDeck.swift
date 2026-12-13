import Foundation
import SwiftData

/// Today's places in Scopri (3, one per segment of the bar under "Scopri").
/// Once you have chosen them all, the day counts for the streak ("🔥 4 giorni di fila") and Scopri goes on with other places.
@Model
final class DailyDeck {
    /// Start of the day the deck belongs to.
    @Attribute(.unique) var day: Date
    /// The day's places, in order.
    var placeIDs: [String]
    /// Those already chosen with "Mi piace" or "Passo".
    var swipedIDs: [String]
    /// When you finished the day's places.
    var completedAt: Date?

    init(day: Date, placeIDs: [String]) {
        self.day = day
        self.placeIDs = placeIDs
        self.swipedIDs = []
    }

    var isCompleted: Bool { completedAt != nil }

    /// The day's places still to choose, in order.
    var remainingIDs: [String] {
        placeIDs.filter { !swipedIDs.contains($0) }
    }

    /// Marks the place as chosen. Returns `true` when this finishes the day's places.
    @discardableResult
    func markSwiped(_ placeID: String, now: Date = .now) -> Bool {
        guard placeIDs.contains(placeID), !swipedIDs.contains(placeID) else { return false }
        swipedIDs.append(placeID)
        guard remainingIDs.isEmpty, completedAt == nil else { return false }
        completedAt = now
        return true
    }
}
