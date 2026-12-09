import Foundation

/// Zona della città o dei dintorni: serve per gli itinerari ("Mezza giornata alla Sanità") e i badge ("Esploratore della Sanità").
/// Le zone fuori città sono piccole apposta (ogni isola ha la sua), così un giro resta fattibile in giornata.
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

    /// Fuori dal centro di Napoli: per arrivarci di solito servono i mezzi o l'auto, non le gambe.
    var isOutsideCity: Bool {
        switch self {
        case .flegrei, .ercolano, .vesuvio, .pompei, .procida, .ischia, .capri: true
        default: false
        }
    }

    /// "Rione Sanità"
    var name: String {
        switch self {
        case .sanita: "Rione Sanità"
        case .centro: "Centro storico"
        case .toledo: "Toledo e Quartieri"
        case .pizzofalcone: "Pizzofalcone e Santa Lucia"
        case .chiaia: "Chiaia e Mergellina"
        case .posillipo: "Posillipo"
        case .vomero: "Vomero"
        case .capodimonte: "Capodimonte"
        case .porto: "Porto e Mercato"
        case .flegrei: "Campi Flegrei"
        case .ercolano: "Ercolano e Miglio d'Oro"
        case .vesuvio: "Vesuvio"
        case .pompei: "Pompei e dintorni"
        case .procida: "Procida"
        case .ischia: "Ischia"
        case .capri: "Capri"
        }
    }

    /// "alla Sanità" → "Mezza giornata alla Sanità"
    var inPhrase: String {
        switch self {
        case .sanita: "alla Sanità"
        case .centro: "nel Centro storico"
        case .toledo: "tra Toledo e i Quartieri"
        case .pizzofalcone: "a Pizzofalcone e Santa Lucia"
        case .chiaia: "tra Chiaia e Mergellina"
        case .posillipo: "a Posillipo"
        case .vomero: "al Vomero"
        case .capodimonte: "a Capodimonte"
        case .porto: "tra Porto e Mercato"
        case .flegrei: "nei Campi Flegrei"
        case .ercolano: "tra Ercolano e il Miglio d'Oro"
        case .vesuvio: "sul Vesuvio"
        case .pompei: "a Pompei e dintorni"
        case .procida: "a Procida"
        case .ischia: "a Ischia"
        case .capri: "a Capri"
        }
    }

    /// "della Sanità" → "Esploratore della Sanità"
    var ofPhrase: String {
        switch self {
        case .sanita: "della Sanità"
        case .centro: "del Centro storico"
        case .toledo: "di Toledo"
        case .pizzofalcone: "di Pizzofalcone"
        case .chiaia: "di Chiaia"
        case .posillipo: "di Posillipo"
        case .vomero: "del Vomero"
        case .capodimonte: "di Capodimonte"
        case .porto: "del Porto"
        case .flegrei: "dei Campi Flegrei"
        case .ercolano: "di Ercolano"
        case .vesuvio: "del Vesuvio"
        case .pompei: "di Pompei"
        case .procida: "di Procida"
        case .ischia: "di Ischia"
        case .capri: "di Capri"
        }
    }
}
