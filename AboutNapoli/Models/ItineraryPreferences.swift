import SwiftUI

/// How you like to get around: the filters of Pulcì's tours. They stay on this iPhone.
/// Defaults: on foot, stops within 10 minutes of each other, half a day.
struct ItineraryPreferences: Equatable {
    /// How you move between stops.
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

    /// How far apart two stops may be, in walking minutes.
    enum Spacing: Int, CaseIterable, Identifiable {
        case veryClose = 5
        case close = 10
        case farther = 20

        var id: Int { rawValue }
        var label: String { String(localized: "Fino a \(rawValue) min a piedi") }
    }

    /// How much time you have, in minutes (visits and travel together).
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

    /// By transport or car a leg lasts at most half an hour: beyond that, the stops do not fit in the same tour.
    static let maxRideMinutes = 30

    /// `UserDefaults` keys of the three filters.
    static let travelKey = "itineraryTravel"
    static let spacingKey = "itinerarySpacing"
    static let lengthKey = "itineraryLength"
}

/// The saved filters, to read in a view: it updates by itself when they change.
@propertyWrapper
struct StoredItineraryPreferences: DynamicProperty {
    @AppStorage(ItineraryPreferences.travelKey) private var travel: ItineraryPreferences.Travel = .walking
    @AppStorage(ItineraryPreferences.spacingKey) private var spacing: ItineraryPreferences.Spacing = .close
    @AppStorage(ItineraryPreferences.lengthKey) private var length: ItineraryPreferences.Length = .half

    var wrappedValue: ItineraryPreferences {
        ItineraryPreferences(travel: travel, spacing: spacing, length: length)
    }
}
