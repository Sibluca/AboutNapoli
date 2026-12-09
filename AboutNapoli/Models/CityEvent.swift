import Foundation
import CoreLocation
import SwiftData

/// Un evento con giorno e ora fissi (concerto, visita guidata, festa…), letto da `events.json`.
/// Se si svolge in uno dei nostri posti, `placeID` lo collega: così copre anche i luoghi con orari fissi.
struct CityEvent: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let summary: String
    /// Inizio, in formato ISO 8601 nel JSON (es. "2026-12-12T20:00:00+01:00").
    let start: Date
    /// Fine; se manca si considerano 2 ore.
    let end: Date?
    /// Il posto di About Napoli in cui si svolge, se c'è.
    let placeID: String?
    /// Indirizzo o nome del luogo, per gli eventi fuori dai nostri posti.
    let address: String?
    let latitude: Double?
    let longitude: Double?
    /// Pagina con informazioni o biglietti.
    let url: URL?

    var endDate: Date { end ?? start.addingTimeInterval(2 * 3_600) }

    var coordinate: CLLocationCoordinate2D? {
        guard let latitude, let longitude else { return nil }
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

/// Un evento che hai aggiunto al calendario dell'app.
@Model
final class ScheduledEvent {
    @Attribute(.unique) var eventID: String
    var addedAt: Date
    /// Identificativo dell'evento nel calendario dell'iPhone, per aggiornarlo o toglierlo.
    var phoneEventID: String?
    /// Identificativo del promemoria locale.
    var notificationID: String?

    init(eventID: String, addedAt: Date = .now) {
        self.eventID = eventID
        self.addedAt = addedAt
    }
}
