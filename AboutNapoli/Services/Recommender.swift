import Foundation

/// Capisce cosa ti piace dalle tue scelte e decide l'ordine delle card.
enum Recommender {
    /// Punteggio per categoria: +2 per ogni "Mi piace", −1 per ogni "Passo", +3 per ogni visita.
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

    /// Prossime card da mostrare, all'infinito:
    /// prima i posti mai visti (ordinati per gusto), poi quelli passati, poi di nuovo tutti.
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

    /// Quanto un posto è "nelle tue corde". Il valore casuale aggiunto in `nextCards` tiene un po' di varietà.
    static func affinity(of place: Place, scores: [PlaceCategory: Double]) -> Double {
        let score = min(max(scores[place.category] ?? 0, -4), 8)
        return score * 0.5 + (place.hiddenGem ? 0.5 : 0)
    }

    /// Frase da mostrare sulla card quando l'app ha capito che ti piace quella categoria.
    static func reason(for place: Place, scores: [PlaceCategory: Double]) -> String? {
        guard (scores[place.category] ?? 0) >= 4 else { return nil }
        return place.category.likePhrase
    }

    /// Le categorie preferite, per il profilo.
    static func favoriteCategories(scores: [PlaceCategory: Double], limit: Int = 3) -> [PlaceCategory] {
        scores
            .filter { $0.value > 0 }
            .sorted { $0.value > $1.value }
            .prefix(limit)
            .map { $0.key }
    }
}
