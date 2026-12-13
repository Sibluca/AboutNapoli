import Foundation
import CoreLocation

/// Builds Pulcì's tours following the filters (`ItineraryPreferences`): how you move,
/// how far apart the stops may be and how much time you have.
///
/// A tour starts from a place and keeps adding the stop closest to the last one that respects the filters,
/// while there is time. So stops stay close, and a zone with many saved places becomes several short tours
/// instead of one very long tour with car rides.
enum ItineraryPlanner {
    /// A tour has at least two stops.
    static let minimumStops = 2
    /// Walking speed: about 4.5 km/h.
    private static let walkingMetersPerMinute: Double = 75
    /// Streets are not straight: 30% is added to the straight-line distance.
    private static let detourFactor: Double = 1.3
    /// By transport or car, in the local traffic: about 25 km/h…
    static let rideMetersPerMinute: Double = 420
    /// …plus a few minutes to wait for the bus or to park.
    static let rideOverheadMinutes = 10
    /// Maximum stops in the ready-made tours Pulcì proposes.
    static let suggestedStops = 5

    // MARK: - Tours

    /// The tours made with your saved places, zone by zone.
    static func itineraries(for places: [Place], preferences: ItineraryPreferences = ItineraryPreferences()) -> [Itinerary] {
        Dictionary(grouping: places, by: \.zone)
            .flatMap { zone, group in
                routes(in: zone, from: group, preferences: preferences, priority: { _ in 0 })
            }
            .sorted(by: listOrder)
    }

    /// Tours to propose: first those made with your saved places, then ready-made tours
    /// picked on your tastes, with places you have not visited yet.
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


    /// A tour from a chosen place that is different every time: the next stop is drawn at random
    /// among the three closest that respect the filters (the closest comes up more often), so stops stay
    /// close but two tours from the same place are not the same. `nil` when no tour starts from there.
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

    /// Tours with more stops first, then by zone and first stop: the order does not change from one time to the next.
    private static func listOrder(_ lhs: Itinerary, _ rhs: Itinerary) -> Bool {
        if lhs.stops.count != rhs.stops.count { return lhs.stops.count > rhs.stops.count }
        if lhs.zone != rhs.zone { return lhs.zone.name < rhs.zone.name }
        return lhs.id < rhs.id
    }

    /// The tours of a zone. Each tour starts from the free place with the highest priority
    /// (on a tie, the westernmost) and always adds the closest stop that respects the filters.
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
            // A place that alone exceeds the available time does not fit in any tour.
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

    // MARK: - Legs

    /// Estimated walking minutes (at least one) for a straight-line distance.
    static func walkingMinutes(meters: CLLocationDistance) -> Int {
        max(1, Int((meters * detourFactor / walkingMetersPerMinute).rounded()))
    }

    /// The leg between two stops according to the filters: on foot when within the chosen distance;
    /// otherwise, only if you also move by transport or car, a leg of at most half an hour.
    /// `nil` when the two stops cannot be in the same tour.
    static func leg(from origin: Place, to destination: Place, preferences: ItineraryPreferences) -> ItineraryLeg? {
        let distance = origin.location.distance(from: destination.location)
        let meters = distance * detourFactor
        let walking = walkingMinutes(meters: distance)
        if walking <= preferences.spacing.rawValue {
            return ItineraryLeg(mode: .walking, minutes: walking, meters: meters)
        }
        guard preferences.travel == .ride else { return nil }
        let minutes = rideOverheadMinutes + Int((meters / rideMetersPerMinute).rounded())
        guard minutes <= ItineraryPreferences.maxRideMinutes else { return nil }
        return ItineraryLeg(mode: .ride, minutes: minutes, meters: meters)
    }
}
