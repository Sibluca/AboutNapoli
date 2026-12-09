import Foundation
import SwiftData

/// Prepara i posti del giorno: ogni giorno 3 posti, scelti in base ai tuoi gusti.
enum DailyPlanner {
    static let cardsPerDay = 3

    /// Il mazzo di oggi; se non esiste ancora lo crea.
    /// Restituisce `nil` solo se non ci sono posti (places.json mancante).
    static func todayDeck(context: ModelContext, store: PlaceStore, now: Date = .now) -> DailyDeck? {
        let today = Calendar.current.startOfDay(for: now)
        let descriptor = FetchDescriptor<DailyDeck>(predicate: #Predicate<DailyDeck> { $0.day == today })
        if let existing = try? context.fetch(descriptor).first {
            return existing
        }
        guard !store.places.isEmpty else { return nil }

        let swipes = (try? context.fetch(FetchDescriptor<SwipeRecord>())) ?? []
        let visits = (try? context.fetch(FetchDescriptor<VisitedPlace>())) ?? []
        let scores = Recommender.categoryScores(swipes: swipes, visits: visits, store: store)

        // Prima i posti mai visti; se ne restano meno di 3, si completa con quelli già passati.
        var chosen: [String] = []
        while chosen.count < cardsPerDay {
            let next = Recommender.nextCards(
                places: store.places,
                swipes: swipes,
                scores: scores,
                excluding: Set(chosen)
            )
            guard !next.isEmpty else { break }
            chosen.append(contentsOf: next.prefix(cardsPerDay - chosen.count).map(\.id))
        }

        let deck = DailyDeck(day: today, placeIDs: chosen)
        context.insert(deck)
        try? context.save()
        return deck
    }
}
