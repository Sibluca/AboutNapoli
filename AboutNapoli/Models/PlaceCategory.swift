import SwiftUI

/// Categoria del posto: etichetta, colori della card e testi per badge e suggerimenti.
enum PlaceCategory: String, Codable, CaseIterable, Identifiable {
    case panorami
    case misteri
    case mare
    case storia
    case arte
    case sapori
    case verde

    var id: String { rawValue }

    /// Testo dell'etichetta, es. "PANORAMI".
    var label: String { name.uppercased(with: AppLanguage.locale) }

    /// "Panorami", "Misteri"…
    var name: String {
        switch self {
        case .panorami: String(localized: "Panorami")
        case .misteri: String(localized: "Misteri")
        case .mare: String(localized: "Mare")
        case .storia: String(localized: "Storia")
        case .arte: String(localized: "Arte")
        case .sapori: String(localized: "Sapori")
        case .verde: String(localized: "Verde")
        }
    }

    /// Usato nei badge: "10 panorami", "5 posti di mare"…
    var badgeNoun: String {
        switch self {
        case .panorami: String(localized: "panorami")
        case .misteri: String(localized: "misteri")
        case .mare: String(localized: "posti di mare")
        case .storia: String(localized: "luoghi della storia")
        case .arte: String(localized: "luoghi d'arte")
        case .sapori: String(localized: "mercati e sapori")
        case .verde: String(localized: "angoli verdi")
        }
    }

    /// Usato sulla card quando l'app ha capito i tuoi gusti.
    var likePhrase: String {
        switch self {
        case .panorami: String(localized: "Ti piacciono i panorami")
        case .misteri: String(localized: "Ti piacciono i misteri")
        case .mare: String(localized: "Ti piace il mare")
        case .storia: String(localized: "Ti piace la storia")
        case .arte: String(localized: "Ti piace l'arte")
        case .sapori: String(localized: "Ti piacciono i sapori")
        case .verde: String(localized: "Ti piace il verde")
        }
    }

    var symbol: String {
        switch self {
        case .panorami: "binoculars.fill"
        case .misteri: "moon.stars.fill"
        case .mare: "water.waves"
        case .storia: "building.columns.fill"
        case .arte: "paintpalette.fill"
        case .sapori: "fork.knife"
        case .verde: "leaf.fill"
        }
    }

    /// Sfumatura della parte alta della card e delle miniature.
    var gradient: [Color] {
        switch self {
        case .panorami: [Color(hex: 0xF2A774), Color(hex: 0xE0623F)]
        case .misteri:  [Color(hex: 0x8F67D9), Color(hex: 0x5A3AA6)]
        case .mare:     [Color(hex: 0x5AAEF0), Color(hex: 0x2F6CC2)]
        case .storia:   [Color(hex: 0x5DB3A2), Color(hex: 0x2E7268)]
        case .arte:     [Color(hex: 0xEE7FA6), Color(hex: 0xB83F76)]
        case .sapori:   [Color(hex: 0xF5C657), Color(hex: 0xE08A2B)]
        case .verde:    [Color(hex: 0x8CCB7E), Color(hex: 0x3F8C4B)]
        }
    }

    /// Colore principale (pin sulle mappe).
    var color: Color { gradient.last ?? Theme.accent }
}
