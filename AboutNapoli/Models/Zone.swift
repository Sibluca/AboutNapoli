import Foundation

/// A zone of the city or its surroundings: used for tours ("Mezza giornata alla Sanità") and collections
/// ("Esploratore della Sanità"). Zones outside the city are small on purpose (each island has its own),
/// so that a tour stays doable in a day.
enum Zone: String, Codable, CaseIterable, Identifiable {
    case sanita
    case centro
    case toledo
    case pizzofalcone
    case chiaia
    case posillipo
    case vomero
    case capodimonte
    case porto
    case flegrei
    case ercolano
    case vesuvio
    case pompei
    case procida
    case ischia
    case capri

    var id: String { rawValue }

    /// Outside central Naples: getting there usually takes transport or a car, not your legs.
    var isOutsideCity: Bool {
        switch self {
        case .flegrei, .ercolano, .vesuvio, .pompei, .procida, .ischia, .capri: true
        default: false
        }
    }

    /// "Rione Sanità"
    var name: String {
        switch self {
        case .sanita: String(localized: "Rione Sanità")
        case .centro: String(localized: "Centro storico")
        case .toledo: String(localized: "Toledo e Quartieri")
        case .pizzofalcone: String(localized: "Pizzofalcone e Santa Lucia")
        case .chiaia: String(localized: "Chiaia e Mergellina")
        case .posillipo: String(localized: "Posillipo")
        case .vomero: String(localized: "Vomero")
        case .capodimonte: String(localized: "Capodimonte")
        case .porto: String(localized: "Porto e Mercato")
        case .flegrei: String(localized: "Campi Flegrei")
        case .ercolano: String(localized: "Ercolano e Miglio d'Oro")
        case .vesuvio: String(localized: "Vesuvio")
        case .pompei: String(localized: "Pompei e dintorni")
        case .procida: String(localized: "Procida")
        case .ischia: String(localized: "Ischia")
        case .capri: String(localized: "Capri")
        }
    }

    /// "alla Sanità" → "Mezza giornata alla Sanità"
    var inPhrase: String {
        switch self {
        case .sanita: String(localized: "alla Sanità")
        case .centro: String(localized: "nel Centro storico")
        case .toledo: String(localized: "tra Toledo e i Quartieri")
        case .pizzofalcone: String(localized: "a Pizzofalcone e Santa Lucia")
        case .chiaia: String(localized: "tra Chiaia e Mergellina")
        case .posillipo: String(localized: "a Posillipo")
        case .vomero: String(localized: "al Vomero")
        case .capodimonte: String(localized: "a Capodimonte")
        case .porto: String(localized: "tra Porto e Mercato")
        case .flegrei: String(localized: "nei Campi Flegrei")
        case .ercolano: String(localized: "tra Ercolano e il Miglio d'Oro")
        case .vesuvio: String(localized: "sul Vesuvio")
        case .pompei: String(localized: "a Pompei e dintorni")
        case .procida: String(localized: "a Procida")
        case .ischia: String(localized: "a Ischia")
        case .capri: String(localized: "a Capri")
        }
    }

    /// "della Sanità" → "Esploratore della Sanità"
    var ofPhrase: String {
        switch self {
        case .sanita: String(localized: "della Sanità")
        case .centro: String(localized: "del Centro storico")
        case .toledo: String(localized: "di Toledo")
        case .pizzofalcone: String(localized: "di Pizzofalcone")
        case .chiaia: String(localized: "di Chiaia")
        case .posillipo: String(localized: "di Posillipo")
        case .vomero: String(localized: "del Vomero")
        case .capodimonte: String(localized: "di Capodimonte")
        case .porto: String(localized: "del Porto")
        case .flegrei: String(localized: "dei Campi Flegrei")
        case .ercolano: String(localized: "di Ercolano")
        case .vesuvio: String(localized: "del Vesuvio")
        case .pompei: String(localized: "di Pompei")
        case .procida: String(localized: "di Procida")
        case .ischia: String(localized: "di Ischia")
        case .capri: String(localized: "di Capri")
        }
    }
}
