import Foundation

/// The practical information of a place (`info` in places.json): hours, entry, booking,
/// accessibility, website and phone, with the source. A missing field has not been verified:
/// the app does not make it up and points to Apple Maps instead.
/// The JSON also has a `kind` field (the kind of access) that the app does not read.
struct PlaceInfo: Codable, Hashable {
    /// How you get in.
    enum Entry: String, Codable {
        case free = "gratuito", paid = "pagamento", donation = "offerta", outsideOnly = "esterno"
        case transitTicket = "biglietto_mezzi"
    }

    /// Whether you need to book.
    enum Booking: String, Codable {
        case required = "obbligatoria", recommended = "consigliata"
        case notNeeded = "non_serve"
    }

    /// Wheelchair access.
    enum Wheelchair: String, Codable {
        case yes = "si"
        case partly = "in_parte"
        case no
    }

    /// Where the information comes from.
    enum Source: String, Codable {
        /// Read on the place's official website.
        case official = "ufficiale"
        /// From OpenStreetMap.
        case osm
        /// From the nature of the place (a square is always open, a church is free to enter).
        case inferred = "luogo"
    }

    /// Hours in a reduced OpenStreetMap syntax (see `OpeningHours`).
    var hours: String?
    /// Hours in words, when they do not fit a weekly pattern.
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
    /// "dicembre 2026": the month the information was checked.
    var checked: String?
    /// Indoors: useful when it rains.
    var indoor: Bool

    /// `hours` parsed, or `nil` when missing or not understood.
    var openingHours: OpeningHours? { hours.flatMap(OpeningHours.init) }
}
