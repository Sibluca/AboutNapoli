import Foundation

/// A leg between two stops: on foot when they are close, otherwise by public transport or car
/// (outside the city a zone's stops can be kilometres apart, for example Pompeii and Stabiae).
struct ItineraryLeg: Hashable {
    /// How the leg is travelled.
    enum Mode: Hashable {
        case walking
        case ride
    }

    let mode: Mode
    /// Estimated minutes for the leg.
    let minutes: Int
    /// Estimated road distance, in metres.
    let meters: Double
}

/// A tour proposed by Pulcì, with nearby places of the same zone (a zone can have more than one).
struct Itinerary: Identifiable, Hashable {
    let zone: Zone
    /// Stops in route order.
    let stops: [Place]
    /// Legs between one stop and the next (`stops.count - 1` values).
    let legs: [ItineraryLeg]

    /// Zone and stops: two tours in the same zone have different stops.
    var id: String { zone.rawValue + ":" + stops.map(\.id).joined(separator: ",") }

    var visitMinutes: Int { stops.reduce(0) { $0 + $1.minutes } }
    var walkingMinutes: Int { legs.filter { $0.mode == .walking }.reduce(0) { $0 + $1.minutes } }
    var rideMinutes: Int { legs.filter { $0.mode == .ride }.reduce(0) { $0 + $1.minutes } }
    var hasRides: Bool { legs.contains { $0.mode == .ride } }
    var totalMinutes: Int { visitMinutes + walkingMinutes + rideMinutes }

    /// "Un giro breve alla Sanità", "Mezza giornata alla Sanità" or "Una giornata nel Centro storico".
    var title: String {
        switch totalMinutes {
        case ...150: String(localized: "Un giro breve \(zone.inPhrase)")
        case ...270: String(localized: "Mezza giornata \(zone.inPhrase)")
        default: String(localized: "Una giornata \(zone.inPhrase)")
        }
    }

    /// "3 tappe · circa 2 ore 30"
    var subtitle: String {
        String(localized: "\(stops.count) tappe · circa \(DateFormatting.duration(totalMinutes))")
    }

    /// "di cui circa 52 minuti a piedi tra le tappe", or including the legs by transport or car.
    var travelSummary: String {
        // "27 minuti", past one hour "1 ora 10": same style as the walking part.
        let ride = rideMinutes < 60 ? String(localized: "\(rideMinutes) minuti") : DateFormatting.duration(rideMinutes)
        switch (walkingMinutes > 0, hasRides) {
        case (true, true):
            return String(localized: "di cui circa \(walkingMinutes) minuti a piedi e \(ride) con i mezzi o in auto tra le tappe")
        case (false, true):
            return String(localized: "di cui circa \(ride) con i mezzi o in auto tra le tappe")
        default:
            return String(localized: "di cui circa \(walkingMinutes) minuti a piedi tra le tappe")
        }
    }
}
