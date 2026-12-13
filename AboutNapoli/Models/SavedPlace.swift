import Foundation
import SwiftData

/// A place the user liked with "Mi piace".
/// With a `scheduledDate` it appears in "In programma", otherwise among the saved places.
@Model
final class SavedPlace {
    @Attribute(.unique) var placeID: String
    var savedAt: Date
    var scheduledDate: Date?
    /// Identifier of the scheduled local notification (to cancel it).
    var notificationID: String?
    /// Identifier of the event in the iPhone calendar, to update or remove it.
    var phoneEventID: String?

    init(placeID: String, savedAt: Date = .now) {
        self.placeID = placeID
        self.savedAt = savedAt
    }
}
