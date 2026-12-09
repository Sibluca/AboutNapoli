import Foundation
import CoreLocation

/// Crea gli itinerari di Pulcì rispettando i filtri (`ItineraryPreferences`): come ti muovi,
/// quanto possono distare le tappe e quanto tempo hai.
///
/// Un giro parte da un posto e aggiunge ogni volta la tappa più vicina all'ultima che rispetta i filtri,
/// finché c'è tempo. Così le tappe restano vicine e una zona con tanti salvati diventa più giri corti,
/// invece di un unico giro lunghissimo con tratti in auto.
enum ItineraryPlanner {
    /// Un giro ha almeno due tappe.
    static let minimumStops = 2
    /// Velocità a piedi: circa 4,5 km/h.
    static let walkingMetersPerMinute: Double = 75
    /// Le strade non sono dritte: si aggiunge il 30% alla distanza in linea d'aria.
    static let detourFactor: Double = 1.3
    /// Con i mezzi o in auto, nel traffico della zona: circa 25 km/h…
    static let rideMetersPerMinute: Double = 420
    /// …più qualche minuto per aspettare il mezzo o parcheggiare.
    static let rideOverheadMinutes = 10
    /// Tappe al massimo nei giri pronti che Pulcì propone quando gli batti il 5.
    static let suggestedStops = 5

    // MARK: - Itinerari

    /// I giri fatti con i tuoi salvati, zona per zona.
    static func itineraries(for places: [Place], preferences: ItineraryPreferences = ItineraryPreferences()) -> [Itinerary] {
        Dictionary(grouping: places, by: \.zone)
            .flatMap { zone, group in
                routes(in: zone, from: group, preferences: preferences, priority: { _ in 0 })
            }
            .sorted(by: listOrder)
    }

    /// Itinerari da proporre quando batti il 5 a Pulcì: prima quelli fatti con i tuoi salvati,
    /// poi giri pronti scelti sui tuoi gusti, con posti non ancora visitati.
    static func suggestions(
        saved: [Place],
        places: [Place],
        scores: [PlaceCategory: Double],
        visitedIDs: Set<String>,
        preferences: ItineraryPreferences = ItineraryPreferences()
    ) -> [Itinerary] {
        let fromSaved = itineraries(for: saved, preferences: preferences)
        let coveredZones = Set(fromSaved.map(\.zone))
        let candidates = places.filter { !visitedIDs.contains($0.id) && !coveredZones.contains($0.zone) }
        let affinity = { (place: Place) in Recommender.affinity(of: place, scores: scores) }

        let ready = Dictionary(grouping: candidates, by: \.zone)
            .compactMap { zone, group -> (itinerary: Itinerary, score: Double)? in
                guard let itinerary = routes(
                    in: zone, from: group, preferences: preferences,
                    priority: affinity, limit: 1, maxStops: suggestedStops
                ).first else { return nil }
                return (itinerary, itinerary.stops.reduce(0) { $0 + affinity($1) })
            }
            .sorted { $0.score > $1.score }
            .map(\.itinerary)

        return fromSaved + ready
    }

    /// Un giro che comincia da un posto scelto (toccato tra i posti di oggi) e aggiunge le tappe più vicine
    /// tra `candidates`, finché c'è tempo. `nil` se il posto da solo supera il tempo o non ha nessuno vicino.
    static func itinerary(
        startingAt start: Place,
        candidates: [Place],
        preferences: ItineraryPreferences = ItineraryPreferences()
    ) -> Itinerary? {
        routes(
            in: start.zone,
            from: [start] + candidates.filter { $0.id != start.id },
            preferences: preferences,
            priority: { $0.id == start.id ? 1 : 0 },
            limit: 1,
            maxStops: suggestedStops
        )
        .first { $0.stops.first?.id == start.id }
    }

    /// Come `itinerary(startingAt:)`, ma ogni volta un giro diverso: la tappa dopo si pesca a caso
    /// tra le tre più vicine che rispettano i filtri (la più vicina esce più spesso), così le tappe restano
    /// vicine ma due giri dallo stesso posto non sono uguali.
    static func variedItinerary(
        startingAt start: Place,
        candidates: [Place],
        preferences: ItineraryPreferences = ItineraryPreferences()
    ) -> Itinerary? {
        guard start.minutes <= preferences.length.rawValue else { return nil }
        var remaining = candidates.filter { $0.id != start.id }
        var stops = [start]
        var legs: [ItineraryLeg] = []
        var total = start.minutes
        let weights = [0.55, 0.3, 0.15]

        while stops.count < suggestedStops, let last = stops.last {
            let options = remaining.indices
                .compactMap { index -> (index: Int, leg: ItineraryLeg)? in
                    let candidate = remaining[index]
                    guard let leg = leg(from: last, to: candidate, preferences: preferences),
                          total + leg.minutes + candidate.minutes <= preferences.length.rawValue else { return nil }
                    return (index, leg)
                }
                .sorted { $0.leg.minutes < $1.leg.minutes }
                .prefix(weights.count)
            guard !options.isEmpty else { break }

            let usable = Array(weights.prefix(options.count))
            var roll = Double.random(in: 0..<usable.reduce(0, +))
            var choice = options[options.startIndex]
            for (option, weight) in zip(options, usable) {
                if roll < weight { choice = option; break }
                roll -= weight
            }
            let next = remaining.remove(at: choice.index)
            stops.append(next)
            legs.append(choice.leg)
            total += choice.leg.minutes + next.minutes
        }
        return stops.count >= minimumStops ? Itinerary(zone: start.zone, stops: stops, legs: legs) : nil
    }

    /// Prima i giri con più tappe, poi per zona e per prima tappa: l'ordine non cambia da una volta all'altra.
    private static func listOrder(_ lhs: Itinerary, _ rhs: Itinerary) -> Bool {
        if lhs.stops.count != rhs.stops.count { return lhs.stops.count > rhs.stops.count }
        if lhs.zone != rhs.zone { return lhs.zone.name < rhs.zone.name }
        return lhs.id < rhs.id
    }

    /// I giri di una zona. Ogni giro parte dal posto con la priorità più alta ancora libero
    /// (a parità, il più a ovest) e aggiunge sempre la tappa più vicina che rispetta i filtri.
    private static func routes(
        in zone: Zone,
        from places: [Place],
        preferences: ItineraryPreferences,
        priority: (Place) -> Double,
        limit: Int = .max,
        maxStops: Int = .max
    ) -> [Itinerary] {
        var remaining = places.sorted {
            let (left, right) = (priority($0), priority($1))
            return left != right ? left > right : $0.longitude < $1.longitude
        }
        var result: [Itinerary] = []

        while !remaining.isEmpty && result.count < limit {
            let seed = remaining.removeFirst()
            // Un posto che da solo supera il tempo a disposizione non entra in nessun giro.
            guard seed.minutes <= preferences.length.rawValue else { continue }

            var stops = [seed]
            var legs: [ItineraryLeg] = []
            var total = seed.minutes

            while stops.count < maxStops, let last = stops.last {
                var best: (index: Int, leg: ItineraryLeg)?
                for (index, candidate) in remaining.enumerated() {
                    guard let leg = leg(from: last, to: candidate, preferences: preferences),
                          total + leg.minutes + candidate.minutes <= preferences.length.rawValue else { continue }
                    if best == nil || leg.minutes < best!.leg.minutes { best = (index, leg) }
                }
                guard let best else { break }
                let next = remaining.remove(at: best.index)
                stops.append(next)
                legs.append(best.leg)
                total += best.leg.minutes + next.minutes
            }

            if stops.count >= minimumStops {
                result.append(Itinerary(zone: zone, stops: stops, legs: legs))
            }
        }
        return result
    }

    // MARK: - Tratti

    static func walkingMinutes(from origin: Place, to destination: Place) -> Int {
        let meters = origin.location.distance(from: destination.location) * detourFactor
        return max(1, Int((meters / walkingMetersPerMinute).rounded()))
    }

    /// Il tratto tra due tappe secondo i filtri: a piedi se basta la distanza scelta;
    /// altrimenti, solo se ti muovi anche con i mezzi o in auto, un tratto di al massimo mezz'ora.
    /// `nil` se le due tappe non possono stare nello stesso giro.
    static func leg(from origin: Place, to destination: Place, preferences: ItineraryPreferences) -> ItineraryLeg? {
        let meters = origin.location.distance(from: destination.location) * detourFactor
        let walking = walkingMinutes(from: origin, to: destination)
        if walking <= preferences.spacing.rawValue {
            return ItineraryLeg(mode: .walking, minutes: walking, meters: meters)
        }
        guard preferences.travel == .ride else { return nil }
        let minutes = rideOverheadMinutes + Int((meters / rideMetersPerMinute).rounded())
        guard minutes <= ItineraryPreferences.maxRideMinutes else { return nil }
        return ItineraryLeg(mode: .ride, minutes: minutes, meters: meters)
    }
}
