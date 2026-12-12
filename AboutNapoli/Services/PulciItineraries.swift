import Foundation
import CoreLocation

/// I giri che Pulcì prepara: dall'Elenco (a sorpresa o vicino a te, ogni volta diversi) e da Siri
/// ("Dammi un giro vicino a me"). Con la pioggia le tappe sono al chiuso (musei, chiese, catacombe…),
/// se così il giro si fa.
@MainActor
enum PulciItineraries {
    /// Da dove partono i giri dell'Elenco.
    enum Mode: String, CaseIterable, Identifiable {
        /// Posti pescati sui tuoi gusti, in zone diverse della città.
        case surprise
        /// I posti più vicini a dove sei.
        case nearby

        var id: String { rawValue }

        var label: String {
            switch self {
            case .surprise: String(localized: "A sorpresa")
            case .nearby: String(localized: "Vicino a me")
            }
        }
    }

    /// I dati che servono per scegliere i posti: salvati, gusti e visite.
    struct Context {
        let store: PlaceStore
        let saved: [SavedPlace]
        let swipes: [SwipeRecord]
        let visits: [VisitedPlace]

        var savedIDs: Set<String> { Set(saved.map(\.placeID)) }
        var visitedIDs: Set<String> { Set(visits.map(\.placeID)) }

        /// I posti da proporre: i tuoi salvati e quelli che non hai ancora visitato.
        var pool: [Place] {
            let savedIDs = savedIDs
            let visitedIDs = visitedIDs
            return store.places.filter { savedIDs.contains($0.id) || !visitedIDs.contains($0.id) }
        }
    }

    // MARK: - Posti di partenza

    /// I posti da cui far partire i giri, uno per card del carosello. A sorpresa: pescati a caso, più spesso
    /// tra le categorie che ti piacciono, prima uno per zona. Vicino a me: i più vicini, in ordine di distanza.
    /// Solo posti da cui con i filtri scelti nasce davvero un giro.
    static func starts(
        mode: Mode,
        count: Int = 6,
        here: CLLocation?,
        context: Context,
        preferences: ItineraryPreferences
    ) -> [Place] {
        let pool = weatherAware(context.pool)
        let ordered: [Place]
        switch mode {
        case .nearby:
            guard let here else { return [] }
            ordered = NearbySheet.nearby(pool, from: here)
        case .surprise:
            let scores = Recommender.categoryScores(swipes: context.swipes, visits: context.visits, store: context.store)
            // Un po' di gusto e molto caso: ogni volta un ordine diverso.
            let shuffled = pool
                .map { ($0, Recommender.affinity(of: $0, scores: scores) + Double.random(in: 0..<4)) }
                .sorted { $0.1 > $1.1 }
                .map(\.0)
            // Prima un posto per zona, così le card girano per la città; poi gli altri.
            var seenZones = Set<Zone>()
            let firstPerZone = shuffled.filter { seenZones.insert($0.zone).inserted }
            let firstIDs = Set(firstPerZone.map(\.id))
            ordered = firstPerZone + shuffled.filter { !firstIDs.contains($0.id) }
        }

        var result: [Place] = []
        for place in ordered.prefix(count * 6) where result.count < count {
            if variedItinerary(from: place, pool: pool, preferences: preferences) != nil {
                result.append(place)
            }
        }
        return result
    }

    /// Un giro nuovo: parte da uno dei posti di partenza che non hai appena usato e varia le tappe.
    /// Vicino a me si sceglie tra i quattro posti più vicini; a sorpresa tra tutti.
    static func generate(
        mode: Mode,
        here: CLLocation?,
        avoiding recent: [String],
        context: Context,
        preferences: ItineraryPreferences
    ) -> Itinerary? {
        let candidates = starts(mode: mode, count: mode == .nearby ? 4 : 8, here: here,
                                context: context, preferences: preferences)
        let fresh = candidates.filter { !recent.contains($0.id) }
        for start in fresh.shuffled() + candidates.shuffled() {
            if let itinerary = startingAt(start, context: context, preferences: preferences) {
                return itinerary
            }
        }
        return nil
    }

    /// Un giro che parte dal posto toccato e prosegue con tappe vicine della sua zona, ogni volta un po' diverse.
    /// Se da lì non nasce un giro, il primo dei giri pronti nella stessa zona.
    static func startingAt(_ place: Place, context: Context, preferences: ItineraryPreferences) -> Itinerary? {
        let pool = context.pool
        if isRaining, let itinerary = variedItinerary(from: place, pool: pool.filter { $0.info?.indoor == true },
                                                      preferences: preferences) {
            return itinerary
        }
        if let itinerary = variedItinerary(from: place, pool: pool, preferences: preferences) {
            return itinerary
        }
        let options = suggestions(context: context, preferences: preferences)
        return options.first { $0.zone == place.zone } ?? options.first
    }

    // MARK: - Giri pronti

    /// I giri da proporre con i filtri scelti: prima quelli con i tuoi salvati, poi quelli pronti sui tuoi gusti.
    /// Con la pioggia solo posti al chiuso; se così non c'è nessun giro, quelli di sempre.
    static func suggestions(context: Context, preferences: ItineraryPreferences) -> [Itinerary] {
        let savedPlaces = context.saved.compactMap { context.store.place(id: $0.placeID) }
        let scores = Recommender.categoryScores(swipes: context.swipes, visits: context.visits, store: context.store)
        let visitedIDs = context.visitedIDs
        func plan(_ keep: (Place) -> Bool) -> [Itinerary] {
            ItineraryPlanner.suggestions(
                saved: savedPlaces.filter(keep),
                places: context.store.places.filter(keep),
                scores: scores,
                visitedIDs: visitedIDs,
                preferences: preferences
            )
        }
        if isRaining {
            let indoor = plan { $0.info?.indoor == true }
            if !indoor.isEmpty { return indoor }
        }
        return plan { _ in true }
    }

    // MARK: - Aiuti

    private static var isRaining: Bool { NaplesWeather.shared.isRaining == true }

    /// Con la pioggia, i posti al chiuso (se ce ne sono abbastanza).
    private static func weatherAware(_ pool: [Place]) -> [Place] {
        guard isRaining else { return pool }
        let indoor = pool.filter { $0.info?.indoor == true }
        return indoor.count >= 6 ? indoor : pool
    }

    /// Un giro vario da un posto, con le altre tappe prese dalla sua zona.
    private static func variedItinerary(from place: Place, pool: [Place], preferences: ItineraryPreferences) -> Itinerary? {
        let sameZone = pool.filter { $0.zone == place.zone && $0.id != place.id }
        return ItineraryPlanner.variedItinerary(startingAt: place, candidates: sameZone, preferences: preferences)
    }
}
