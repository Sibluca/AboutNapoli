import Foundation

/// Un tratto tra due tappe: a piedi se sono vicine, altrimenti con i mezzi o in auto
/// (fuori città le tappe di una zona possono essere a diversi chilometri, per esempio Pompei e Stabia).
struct ItineraryLeg: Hashable {
    enum Mode: Hashable {
        case walking
        case ride
    }

    let mode: Mode
    /// Minuti stimati per il tratto.
    let minutes: Int
    /// Distanza stimata su strada, in metri.
    let meters: Double
}

/// Un giro proposto da Pulcì con posti vicini della stessa zona (una zona può averne più d'uno).
struct Itinerary: Identifiable, Hashable {
    let zone: Zone
    /// Tappe in ordine di percorso.
    let stops: [Place]
    /// Tratti tra una tappa e la successiva (`stops.count - 1` valori).
    let legs: [ItineraryLeg]

    /// Zona e tappe: due giri nella stessa zona hanno tappe diverse.
    var id: String { zone.rawValue + ":" + stops.map(\.id).joined(separator: ",") }

    var visitMinutes: Int { stops.reduce(0) { $0 + $1.minutes } }
    var walkingMinutes: Int { legs.filter { $0.mode == .walking }.reduce(0) { $0 + $1.minutes } }
    var rideMinutes: Int { legs.filter { $0.mode == .ride }.reduce(0) { $0 + $1.minutes } }
    var hasRides: Bool { legs.contains { $0.mode == .ride } }
    var totalMinutes: Int { visitMinutes + walkingMinutes + rideMinutes }

    /// "Un giro breve alla Sanità", "Mezza giornata alla Sanità" oppure "Una giornata nel Centro storico"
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

    /// "di cui circa 52 minuti a piedi tra le tappe", oppure con anche i tratti con i mezzi o in auto.
    var travelSummary: String {
        // "27 minuti", oltre l'ora "1 ora 10": stesso stile della parte a piedi.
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
