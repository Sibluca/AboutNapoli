import Foundation

/// Le informazioni pratiche di un posto (`info` in places.json): orari, ingresso, prenotazione,
/// accessibilità, sito e telefono, con la fonte. Un campo che manca non è stato verificato:
/// l'app non lo inventa e rimanda ad Apple Mappe.
struct PlaceInfo: Codable, Hashable {
    /// Tipo di accesso, deciso per natura del luogo.
    enum Kind: String, Codable {
        case aperto, chiesa, luogo, esterno, mercato, locale, teatro, stazione, trasporto, parco, natura
    }

    enum Entry: String, Codable {
        case gratuito, pagamento, offerta, esterno
        case bigliettoMezzi = "biglietto_mezzi"
    }

    enum Booking: String, Codable {
        case obbligatoria, consigliata
        case nonServe = "non_serve"
    }

    enum Wheelchair: String, Codable {
        case si
        case inParte = "in_parte"
        case no
    }

    enum Source: String, Codable {
        /// Letto sul sito ufficiale del luogo.
        case ufficiale
        /// Da OpenStreetMap.
        case osm
        /// Dalla natura del luogo (una piazza è sempre aperta, una chiesa ha l'ingresso libero).
        case luogo
    }

    let kind: Kind
    /// Orari in una sintassi ridotta di OpenStreetMap (vedi `OpeningHours`).
    var hours: String?
    /// Orari a parole, quando non stanno in uno schema settimanale.
    var hoursText: String?
    var hoursNote: String?
    var entry: Entry?
    var price: String?
    var booking: Booking?
    var wheelchair: Wheelchair?
    var wheelchairNote: String?
    var website: String?
    var phone: String?
    var source: Source?
    var sourceURL: String?
    /// "dicembre 2026"
    var checked: String?
    /// Al chiuso: utile quando piove.
    var indoor: Bool

    var openingHours: OpeningHours? { hours.flatMap(OpeningHours.init) }
}
