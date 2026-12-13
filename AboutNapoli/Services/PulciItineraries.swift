import Foundation
import CoreLocation

/// The tours Pulcì prepares: from Elenco (surprise or near you, different every time) and from Siri
/// ("Dammi un giro vicino a me"). When it rains the stops are indoors (museums, churches, catacombs…),
/// as long as that still makes a tour.
@MainActor
enum PulciItineraries {
    /// Where the tours in Elenco start from.
    enum Mode: String, CaseIterable, Identifiable {
        /// Places drawn on your tastes, in different zones of the city.
        case surprise
        /// The places closest to where you are.
        case nearby

        var id: String { rawValue }

        var label: String {
            switch self {
            case .surprise: String(localized: "A sorpresa")
            case .nearby: String(localized: "Vicino a me")
            }
        }
    }

    /// What it takes to choose the places: saved places, tastes and visits.
    struct Context {
        let store: PlaceStore
        let saved: [SavedPlace]
        let swipes: [SwipeRecord]
        let visits: [VisitedPlace]

        var savedIDs: Set<String> { Set(saved.map(\.placeID)) }
        var visitedIDs: Set<String> { Set(visits.map(\.placeID)) }

        /// The places to propose: your saved places and those you have not visited yet.
        var pool: [Place] {
            let savedIDs = savedIDs
            let visitedIDs = visitedIDs
            return store.places.filter { savedIDs.contains($0.id) || !visitedIDs.contains($0.id) }
        }
    }

    // MARK: - Starting places

    /// The places the tours start from, one per carousel card. Surprise: drawn at random, more often
    /// among the categories you like, one per zone first. Near me: the closest, by distance.
    /// Only places from which, with the chosen filters, a tour really starts.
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
            // A little taste and a lot of chance: a different order every time.
            let shuffled = pool
                .map { ($0, Recommender.affinity(of: $0, scores: scores) + Double.random(in: 0..<4)) }
                .sorted { $0.1 > $1.1 }
                .map(\.0)
            // One place per zone first, so the cards travel around the city; then the others.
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

    /// A new tour: it starts from one of the starting places you have not just used, with varied stops.
    /// Near me picks among the four closest places; surprise among all of them.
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

    /// A tour that starts from the tapped place and goes on with nearby stops of its zone, a bit different every time.
    /// When no tour starts from there, the first ready-made tour of the same zone.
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

    // MARK: - Ready-made tours

    /// The tours to propose with the chosen filters: first those with your saved places, then the ready-made ones
    /// on your tastes. When it rains only indoor places; if that gives no tour, the usual ones.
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

    // MARK: - Helpers

    /// True when Open-Meteo says it is raining in Naples.
    private static var isRaining: Bool { NaplesWeather.shared.isRaining == true }

    /// When it rains, the indoor places (if there are enough of them).
    private static func weatherAware(_ pool: [Place]) -> [Place] {
        guard isRaining else { return pool }
        let indoor = pool.filter { $0.info?.indoor == true }
        return indoor.count >= 6 ? indoor : pool
    }

    /// A varied tour from a place, with the other stops taken from its zone.
    private static func variedItinerary(from place: Place, pool: [Place], preferences: ItineraryPreferences) -> Itinerary? {
        let sameZone = pool.filter { $0.zone == place.zone && $0.id != place.id }
        return ItineraryPlanner.variedItinerary(startingAt: place, candidates: sameZone, preferences: preferences)
    }
}
