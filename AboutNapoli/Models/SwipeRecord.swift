import Foundation
import SwiftData

/// Cosa hai fatto con una card: "Mi piace" o "Passo". Serve a capire i tuoi gusti.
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

extension ModelContext {
    /// Registra (o aggiorna) la scelta fatta su un posto.
    func recordSwipe(placeID: String, liked: Bool) {
        let target = placeID
        let descriptor = FetchDescriptor<SwipeRecord>(predicate: #Predicate<SwipeRecord> { $0.placeID == target })
        if let existing = try? fetch(descriptor).first {
            existing.liked = liked
            existing.date = .now
        } else {
            insert(SwipeRecord(placeID: placeID, liked: liked))
        }
    }

    /// Il posto tra i salvati, se c'è.
    func savedPlace(id placeID: String) -> SavedPlace? {
        let target = placeID
        return try? fetch(FetchDescriptor<SavedPlace>(predicate: #Predicate<SavedPlace> { $0.placeID == target })).first
    }

    /// Salva il posto nel profilo, se non c'è già.
    func savePlace(id placeID: String) {
        let target = placeID
        let descriptor = FetchDescriptor<SavedPlace>(predicate: #Predicate<SavedPlace> { $0.placeID == target })
        if ((try? fetchCount(descriptor)) ?? 0) == 0 {
            insert(SavedPlace(placeID: placeID))
        }
    }

    /// Segna il posto come visitato. Restituisce `true` se è una visita nuova.
    @discardableResult
    func markVisited(placeID: String) -> Bool {
        let target = placeID
        let descriptor = FetchDescriptor<VisitedPlace>(predicate: #Predicate<VisitedPlace> { $0.placeID == target })
        guard ((try? fetchCount(descriptor)) ?? 0) == 0 else { return false }
        insert(VisitedPlace(placeID: placeID))
        return true
    }
}
