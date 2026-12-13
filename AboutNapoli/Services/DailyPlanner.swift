import Foundation
import SwiftData

/// Prepares the day's places: 3 places every day, picked on your tastes.
enum DailyPlanner {
    static let cardsPerDay = 3

    /// Today's deck; creates it if it does not exist yet.
    /// Returns `nil` only when there are no places (places.json missing).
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

        // Never-seen places first; if fewer than 3 are left, the skipped ones fill the deck.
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
