import Foundation
import CoreLocation
import SwiftData

/// An event with a fixed day and time (concert, guided tour, feast…), read from `events.json`.
/// When it takes place at one of our places, `placeID` links them: this also covers places with fixed times.
struct CityEvent: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let summary: String
    /// Start, in ISO 8601 in the JSON (e.g. "2026-12-12T20:00:00+01:00").
    let start: Date
    /// End; when missing the event lasts 2 hours.
    let end: Date?
    /// The About Napoli place where it takes place, if any.
    let placeID: String?
    /// Address or venue name, for events outside our places.
    let address: String?
    let latitude: Double?
    let longitude: Double?
    /// Page with information or tickets.
    let url: URL?

    /// The end, or two hours after the start.
    var endDate: Date { end ?? start.addingTimeInterval(2 * 3_600) }

    /// Where it takes place, for events outside our places.
    var coordinate: CLLocationCoordinate2D? {
        guard let latitude, let longitude else { return nil }
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

/// An event you added to the app's calendar.
@Model
final class ScheduledEvent {
    @Attribute(.unique) var eventID: String
    var addedAt: Date
    /// Identifier of the event in the iPhone calendar, to update or remove it.
    var phoneEventID: String?
    /// Identifier of the local reminder.
    var notificationID: String?

    init(eventID: String, addedAt: Date = .now) {
        self.eventID = eventID
        self.addedAt = addedAt
    }
}
