import Foundation
import SwiftData

/// I posti del giorno in Scopri (3, uno per segmento della barra sotto "Scopri").
/// Quando li hai scelti tutti il giorno conta per la serie "🔥 4 giorni di fila" e Scopri continua con altri posti.
@Model
final class DailyDeck {
    /// Inizio del giorno a cui si riferisce il mazzo.
    @Attribute(.unique) var day: Date
    /// I posti del giorno, in ordine.
    var placeIDs: [String]
    /// Quelli già scelti con "Mi piace" o "Passo".
    var swipedIDs: [String]
    /// Quando hai finito i posti del giorno.
    var completedAt: Date?

    init(day: Date, placeIDs: [String]) {
        self.day = day
        self.placeIDs = placeIDs
        self.swipedIDs = []
    }

    var isCompleted: Bool { completedAt != nil }

    /// Posti del giorno ancora da scegliere, in ordine.
    var remainingIDs: [String] {
        placeIDs.filter { !swipedIDs.contains($0) }
    }

    /// Segna il posto come scelto. Restituisce `true` se con questo hai finito i posti del giorno.
    @discardableResult
    func markSwiped(_ placeID: String, now: Date = .now) -> Bool {
        guard placeIDs.contains(placeID), !swipedIDs.contains(placeID) else { return false }
        swipedIDs.append(placeID)
        guard remainingIDs.isEmpty, completedAt == nil else { return false }
        completedAt = now
        return true
    }
}
