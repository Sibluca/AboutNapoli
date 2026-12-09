import Foundation

/// I giri che Pulcì propone, usati dall'Elenco (tocchi un posto di oggi) e da Siri ("Dammi un giro vicino a me").
/// Con la pioggia le tappe sono al chiuso (musei, chiese, catacombe…), se così il giro si fa.
@MainActor
enum PulciItineraries {
    /// Un giro che parte dal posto toccato e prosegue con le tappe vicine della sua zona: i tuoi salvati
    /// e i posti che non hai ancora visitato. Se da lì non nasce un giro, il primo dei giri pronti nella stessa zona.
    static func startingAt(
        _ place: Place,
        store: PlaceStore,
        saved: [SavedPlace],
        swipes: [SwipeRecord],
        visits: [VisitedPlace],
        preferences: ItineraryPreferences
    ) -> Itinerary? {
        let savedIDs = Set(saved.map(\.placeID))
        let visitedIDs = Set(visits.map(\.placeID))
        let nearby = store.places.filter {
            $0.zone == place.zone && $0.id != place.id && (savedIDs.contains($0.id) || !visitedIDs.contains($0.id))
        }
        if isRaining {
            let indoor = nearby.filter { $0.info?.indoor == true }
            if let itinerary = ItineraryPlanner.itinerary(startingAt: place, candidates: indoor, preferences: preferences) {
                return itinerary
            }
        }
        if let itinerary = ItineraryPlanner.itinerary(startingAt: place, candidates: nearby, preferences: preferences) {
            return itinerary
        }
        let options = suggestions(store: store, saved: saved, swipes: swipes, visits: visits, preferences: preferences)
        return options.first { $0.zone == place.zone } ?? options.first
    }

    /// I giri da proporre con i filtri scelti: prima quelli con i tuoi salvati, poi quelli pronti sui tuoi gusti.
    /// Con la pioggia solo posti al chiuso; se così non c'è nessun giro, quelli di sempre.
    static func suggestions(
        store: PlaceStore,
        saved: [SavedPlace],
        swipes: [SwipeRecord],
        visits: [VisitedPlace],
        preferences: ItineraryPreferences
    ) -> [Itinerary] {
        let savedPlaces = saved.compactMap { store.place(id: $0.placeID) }
        let scores = Recommender.categoryScores(swipes: swipes, visits: visits, store: store)
        let visitedIDs = Set(visits.map(\.placeID))
        func plan(_ keep: (Place) -> Bool) -> [Itinerary] {
            ItineraryPlanner.suggestions(
                saved: savedPlaces.filter(keep),
                places: store.places.filter(keep),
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

    private static var isRaining: Bool { NaplesWeather.shared.isRaining == true }
}
