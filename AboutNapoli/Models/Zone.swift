import Foundation

/// A zone of the city or its surroundings: used for tours ("Mezza giornata alla Sanità") and collections
/// ("Esploratore della Sanità"). Zones outside the city are small on purpose (each island has its own),
/// so that a tour stays doable in a day.
enum Zone: String, Codable, CaseIterable, Identifiable {
    case sanita
    case historicCentre = "centro"
    case toledo
    case pizzofalcone
    case chiaia
    case posillipo
    case vomero
    case capodimonte
    case port = "porto"
    case phlegraeanFields = "flegrei"
    case herculaneum = "ercolano"
    case vesuvius = "vesuvio"
    case pompeii = "pompei"
    case procida
    case ischia
    case capri

    var id: String { rawValue }

    /// Outside central Naples: getting there usually takes transport or a car, not your legs.
    var isOutsideCity: Bool {
        switch self {
        case .phlegraeanFields, .herculaneum, .vesuvius, .pompeii, .procida, .ischia, .capri: true
        default: false
        }
    }

    /// "Rione Sanità"
    var name: String {
        switch self {
        case .sanita: String(localized: "Rione Sanità")
        case .historicCentre: String(localized: "Centro storico")
        case .toledo: String(localized: "Toledo e Quartieri")
        case .pizzofalcone: String(localized: "Pizzofalcone e Santa Lucia")
        case .chiaia: String(localized: "Chiaia e Mergellina")
        case .posillipo: String(localized: "Posillipo")
        case .vomero: String(localized: "Vomero")
        case .capodimonte: String(localized: "Capodimonte")
        case .port: String(localized: "Porto e Mercato")
        case .phlegraeanFields: String(localized: "Campi Flegrei")
        case .herculaneum: String(localized: "Ercolano e Miglio d'Oro")
        case .vesuvius: String(localized: "Vesuvio")
        case .pompeii: String(localized: "Pompei e dintorni")
        case .procida: String(localized: "Procida")
        case .ischia: String(localized: "Ischia")
        case .capri: String(localized: "Capri")
        }
    }

    /// "alla Sanità" → "Mezza giornata alla Sanità"
    var inPhrase: String {
        switch self {
        case .sanita: String(localized: "alla Sanità")
        case .historicCentre: String(localized: "nel Centro storico")
        case .toledo: String(localized: "tra Toledo e i Quartieri")
        case .pizzofalcone: String(localized: "a Pizzofalcone e Santa Lucia")
        case .chiaia: String(localized: "tra Chiaia e Mergellina")
        case .posillipo: String(localized: "a Posillipo")
        case .vomero: String(localized: "al Vomero")
        case .capodimonte: String(localized: "a Capodimonte")
        case .port: String(localized: "tra Porto e Mercato")
        case .phlegraeanFields: String(localized: "nei Campi Flegrei")
        case .herculaneum: String(localized: "tra Ercolano e il Miglio d'Oro")
        case .vesuvius: String(localized: "sul Vesuvio")
        case .pompeii: String(localized: "a Pompei e dintorni")
        case .procida: String(localized: "a Procida")
        case .ischia: String(localized: "a Ischia")
        case .capri: String(localized: "a Capri")
        }
    }

    /// "della Sanità" → "Esploratore della Sanità"
    var ofPhrase: String {
        switch self {
        case .sanita: String(localized: "della Sanità")
        case .historicCentre: String(localized: "del Centro storico")
        case .toledo: String(localized: "di Toledo")
        case .pizzofalcone: String(localized: "di Pizzofalcone")
        case .chiaia: String(localized: "di Chiaia")
        case .posillipo: String(localized: "di Posillipo")
        case .vomero: String(localized: "del Vomero")
        case .capodimonte: String(localized: "di Capodimonte")
        case .port: String(localized: "del Porto")
        case .phlegraeanFields: String(localized: "dei Campi Flegrei")
        case .herculaneum: String(localized: "di Ercolano")
        case .vesuvius: String(localized: "del Vesuvio")
        case .pompeii: String(localized: "di Pompei")
        case .procida: String(localized: "di Procida")
        case .ischia: String(localized: "di Ischia")
        case .capri: String(localized: "di Capri")
        }
    }
}
