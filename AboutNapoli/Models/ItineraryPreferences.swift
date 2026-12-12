import SwiftUI

/// Come vuoi girare: i filtri degli itinerari di Pulcì. Restano su questo iPhone.
/// Di base: a piedi, tappe entro 10 minuti l'una dall'altra, mezza giornata.
struct ItineraryPreferences: Equatable {
    /// Come ti muovi tra le tappe.
    enum Travel: String, CaseIterable, Identifiable {
        case walking
        case ride

        var id: String { rawValue }

        var label: String {
            switch self {
            case .walking: String(localized: "A piedi")
            case .ride: String(localized: "Mezzi o auto")
            }
        }
    }

    /// Quanto possono distare due tappe, in minuti a piedi.
    enum Spacing: Int, CaseIterable, Identifiable {
        case veryClose = 5
        case close = 10
        case farther = 20

        var id: Int { rawValue }
        var label: String { String(localized: "Fino a \(rawValue) min a piedi") }
    }

    /// Quanto tempo hai, in minuti (visite e spostamenti insieme).
    enum Length: Int, CaseIterable, Identifiable {
        case short = 150
        case half = 270
        case full = 480

        var id: Int { rawValue }

        var label: String {
            switch self {
            case .short: String(localized: "Un paio d'ore")
            case .half: String(localized: "Mezza giornata")
            case .full: String(localized: "Una giornata")
            }
        }
    }

    var travel: Travel = .walking
    var spacing: Spacing = .close
    var length: Length = .half

    /// Con i mezzi o in auto un tratto dura al massimo mezz'ora: oltre, le tappe non stanno nello stesso giro.
    static let maxRideMinutes = 30

    static let travelKey = "itineraryTravel"
    static let spacingKey = "itinerarySpacing"
    static let lengthKey = "itineraryLength"
}

/// I filtri salvati, da leggere in una vista: si aggiorna da sola quando li cambi.
@propertyWrapper
struct StoredItineraryPreferences: DynamicProperty {
    @AppStorage(ItineraryPreferences.travelKey) private var travel: ItineraryPreferences.Travel = .walking
    @AppStorage(ItineraryPreferences.spacingKey) private var spacing: ItineraryPreferences.Spacing = .close
    @AppStorage(ItineraryPreferences.lengthKey) private var length: ItineraryPreferences.Length = .half

    var wrappedValue: ItineraryPreferences {
        ItineraryPreferences(travel: travel, spacing: spacing, length: length)
    }
}
