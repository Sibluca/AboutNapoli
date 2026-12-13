import Foundation

/// Learns what you like from your choices and decides the order of the cards.
enum Recommender {
    /// Score per category: +2 for each "Mi piace", −1 for each "Passo", +3 for each visit.
    static func categoryScores(swipes: [SwipeRecord], visits: [VisitedPlace], store: PlaceStore) -> [PlaceCategory: Double] {
        var scores: [PlaceCategory: Double] = [:]
        for swipe in swipes {
            guard let place = store.place(id: swipe.placeID) else { continue }
            scores[place.category, default: 0] += swipe.liked ? 2 : -1
        }
        for visit in visits {
            guard let place = store.place(id: visit.placeID) else { continue }
            scores[place.category, default: 0] += 3
        }
        return scores
    }

    /// The next cards to show, endlessly:
    /// first the places never seen (sorted by taste), then the skipped ones, then all of them again.
    static func nextCards(
        places: [Place],
        swipes: [SwipeRecord],
        scores: [PlaceCategory: Double],
        excluding excluded: Set<String>
    ) -> [Place] {
        let decisions = Dictionary(swipes.map { ($0.placeID, $0.liked) }, uniquingKeysWith: { first, _ in first })
        let available = places.filter { !excluded.contains($0.id) }

        var pool = available.filter { decisions[$0.id] == nil }
        if pool.isEmpty { pool = available.filter { decisions[$0.id] == false } }
        if pool.isEmpty { pool = available }

        return pool
            .map { place in (place, affinity(of: place, scores: scores) + Double.random(in: 0...2)) }
            .sorted { $0.1 > $1.1 }
            .map { $0.0 }
    }

    /// How much a place is "your thing". The random value added in `nextCards` keeps some variety.
    static func affinity(of place: Place, scores: [PlaceCategory: Double]) -> Double {
        let score = min(max(scores[place.category] ?? 0, -4), 8)
        return score * 0.5 + (place.hiddenGem ? 0.5 : 0)
    }

    /// The sentence for the card once the app has learned you like that category.
    static func reason(for place: Place, scores: [PlaceCategory: Double]) -> String? {
        guard (scores[place.category] ?? 0) >= 4 else { return nil }
        return place.category.likePhrase
    }

    /// The favourite categories, for the Achievements.
    static func favoriteCategories(scores: [PlaceCategory: Double], limit: Int = 3) -> [PlaceCategory] {
        scores
            .filter { $0.value > 0 }
            .sorted { $0.value > $1.value }
            .prefix(limit)
            .map { $0.key }
    }
}
