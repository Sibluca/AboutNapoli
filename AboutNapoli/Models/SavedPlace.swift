import Foundation
import SwiftData

/// Un posto a cui l'utente ha messo "Mi piace".
/// Se `scheduledDate` è valorizzata compare in "In calendario", altrimenti in "Salvati".
@Model
final class SavedPlace {
    @Attribute(.unique) var placeID: String
    var savedAt: Date
    var scheduledDate: Date?
    /// Identificativo della notifica locale programmata (per poterla annullare).
    var notificationID: String?
    /// Identificativo dell'evento nel calendario dell'iPhone, per aggiornarlo o toglierlo.
    var phoneEventID: String?

    init(placeID: String, savedAt: Date = .now) {
        self.placeID = placeID
        self.savedAt = savedAt
    }
}
