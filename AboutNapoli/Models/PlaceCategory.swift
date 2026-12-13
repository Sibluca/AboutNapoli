import SwiftUI

/// Category of a place: name, card colors and texts for collections and suggestions.
enum PlaceCategory: String, Codable, CaseIterable, Identifiable {
    case views = "panorami"
    case mysteries = "misteri"
    case sea = "mare"
    case history = "storia"
    case art = "arte"
    case food = "sapori"
    case green = "verde"

    var id: String { rawValue }


    /// "Panorami", "Misteri"…
    var name: String {
        switch self {
        case .views: String(localized: "Panorami")
        case .mysteries: String(localized: "Misteri")
        case .sea: String(localized: "Mare")
        case .history: String(localized: "Storia")
        case .art: String(localized: "Arte")
        case .food: String(localized: "Sapori")
        case .green: String(localized: "Verde")
        }
    }

    /// Used in collections: "10 panorami", "5 posti di mare"…
    var badgeNoun: String {
        switch self {
        case .views: String(localized: "panorami")
        case .mysteries: String(localized: "misteri")
        case .sea: String(localized: "posti di mare")
        case .history: String(localized: "luoghi della storia")
        case .art: String(localized: "luoghi d'arte")
        case .food: String(localized: "mercati e sapori")
        case .green: String(localized: "angoli verdi")
        }
    }

    /// Shown on the card once the app has learned your tastes.
    var likePhrase: String {
        switch self {
        case .views: String(localized: "Ti piacciono i panorami")
        case .mysteries: String(localized: "Ti piacciono i misteri")
        case .sea: String(localized: "Ti piace il mare")
        case .history: String(localized: "Ti piace la storia")
        case .art: String(localized: "Ti piace l'arte")
        case .food: String(localized: "Ti piacciono i sapori")
        case .green: String(localized: "Ti piace il verde")
        }
    }

    /// SF Symbol of the category.
    var symbol: String {
        switch self {
        case .views: "binoculars.fill"
        case .mysteries: "moon.stars.fill"
        case .sea: "water.waves"
        case .history: "building.columns.fill"
        case .art: "paintpalette.fill"
        case .food: "fork.knife"
        case .green: "leaf.fill"
        }
    }

    /// Gradient of the top of the card and of the thumbnails.
    var gradient: [Color] {
        switch self {
        case .views: [Color(hex: 0xF2A774), Color(hex: 0xE0623F)]
        case .mysteries:  [Color(hex: 0x8F67D9), Color(hex: 0x5A3AA6)]
        case .sea:     [Color(hex: 0x5AAEF0), Color(hex: 0x2F6CC2)]
        case .history:   [Color(hex: 0x5DB3A2), Color(hex: 0x2E7268)]
        case .art:     [Color(hex: 0xEE7FA6), Color(hex: 0xB83F76)]
        case .food:   [Color(hex: 0xF5C657), Color(hex: 0xE08A2B)]
        case .green:    [Color(hex: 0x8CCB7E), Color(hex: 0x3F8C4B)]
        }
    }

    /// Main color (pins on the maps).
    var color: Color { gradient.last ?? Theme.accent }
}
