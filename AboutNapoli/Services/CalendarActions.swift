import Foundation
import SwiftData

/// Aggiungere, spostare e togliere uscite tiene allineati tre posti: il calendario dell'app,
/// il promemoria del giorno prima e il calendario dell'iPhone. Tutte le schermate passano da qui.
@MainActor
enum CalendarActions {

    // MARK: - Posti

    /// Mette (o sposta) un posto salvato in calendario.
    static func schedule(_ item: SavedPlace, place: Place, at date: Date, phone: PhoneCalendar) async {
        ReminderScheduler.cancel(item.notificationID)
        item.scheduledDate = date
        item.notificationID = await ReminderScheduler.scheduleReminder(for: place, visitDate: date)
        if await phone.prepare() {
            item.phoneEventID = phone.upsert(
                existingID: item.phoneEventID,
                title: place.title,
                start: date,
                end: date.addingTimeInterval(TimeInterval(max(place.minutes, 30) * 60)),
                location: "\(place.title), \(place.zone.name)",
                coordinate: place.coordinate,
                notes: String(localized: "\(place.summary)\n\nDa About Napoli"),
                url: mapsURL(title: place.title, latitude: place.latitude, longitude: place.longitude)
            )
        }
    }

    /// Toglie il posto dal calendario (resta tra i salvati).
    static func unschedule(_ item: SavedPlace, phone: PhoneCalendar) {
        ReminderScheduler.cancel(item.notificationID)
        phone.remove(item.phoneEventID)
        item.scheduledDate = nil
        item.notificationID = nil
        item.phoneEventID = nil
    }

    /// Quello che serve per rimettere un posto appena tolto dai salvati (il toast "Annulla").
    struct RemovedSaved {
        let placeID: String
        let savedAt: Date
        let scheduledDate: Date?
    }

    /// Toglie il posto dai salvati, insieme a promemoria ed evento sull'iPhone.
    /// Restituisce cosa c'era, per poterlo rimettere con `restore`.
    @discardableResult
    static func removeSaved(_ item: SavedPlace, context: ModelContext, phone: PhoneCalendar) -> RemovedSaved {
        let removed = RemovedSaved(placeID: item.placeID, savedAt: item.savedAt, scheduledDate: item.scheduledDate)
        ReminderScheduler.cancel(item.notificationID)
        phone.remove(item.phoneEventID)
        context.delete(item)
        return removed
    }

    /// "Annulla": il posto torna tra i salvati al suo posto in elenco, con la sua uscita,
    /// il promemoria e l'evento sull'iPhone.
    static func restore(_ removed: RemovedSaved, context: ModelContext, places: PlaceStore, phone: PhoneCalendar) async {
        let target = removed.placeID
        let existing = try? context.fetch(FetchDescriptor<SavedPlace>(predicate: #Predicate { $0.placeID == target })).first
        let item = existing ?? SavedPlace(placeID: removed.placeID, savedAt: removed.savedAt)
        if existing == nil { context.insert(item) }
        if let date = removed.scheduledDate, item.scheduledDate == nil, let place = places.place(id: removed.placeID) {
            await schedule(item, place: place, at: date, phone: phone)
        }
    }

    // MARK: - Eventi a orario fisso

    /// Aggiunge un evento con il suo giorno e la sua ora: nessuna scelta da fare.
    static func add(_ event: CityEvent, context: ModelContext, places: PlaceStore, phone: PhoneCalendar) async {
        let target = event.id
        let existing = try? context.fetch(FetchDescriptor<ScheduledEvent>(predicate: #Predicate { $0.eventID == target })).first
        let scheduled = existing ?? ScheduledEvent(eventID: event.id)
        if existing == nil { context.insert(scheduled) }

        ReminderScheduler.cancel(scheduled.notificationID)
        scheduled.notificationID = await ReminderScheduler.scheduleReminder(title: event.title, key: event.id, visitDate: event.start)
        if await phone.prepare() {
            scheduled.phoneEventID = upsertOnPhone(event, existingID: scheduled.phoneEventID, places: places, phone: phone)
        }
    }

    /// Toglie l'evento dal calendario dell'app e dall'iPhone.
    static func remove(_ scheduled: ScheduledEvent, context: ModelContext, phone: PhoneCalendar) {
        ReminderScheduler.cancel(scheduled.notificationID)
        phone.remove(scheduled.phoneEventID)
        context.delete(scheduled)
    }

    // MARK: - Tutto insieme

    /// Quando si accende la sincronia: porta sull'iPhone tutte le uscite già in calendario.
    /// Con `onlyMissing` tocca solo quelle che non ci sono mai arrivate (programmate prima del permesso
    /// o con la sincronia spenta), da oggi in poi: è il recupero che parte all'avvio e quando arriva il permesso.
    static func syncAll(context: ModelContext, places: PlaceStore, events: EventStore, phone: PhoneCalendar, onlyMissing: Bool = false) {
        guard phone.isActive else { return }
        let today = Calendar.current.startOfDay(for: .now)
        func wanted(_ phoneEventID: String?, _ date: Date) -> Bool {
            !onlyMissing || (phoneEventID == nil && date >= today)
        }

        let saved = (try? context.fetch(FetchDescriptor<SavedPlace>())) ?? []
        for item in saved {
            guard let date = item.scheduledDate, wanted(item.phoneEventID, date),
                  let place = places.place(id: item.placeID) else { continue }
            item.phoneEventID = phone.upsert(
                existingID: item.phoneEventID,
                title: place.title,
                start: date,
                end: date.addingTimeInterval(TimeInterval(max(place.minutes, 30) * 60)),
                location: "\(place.title), \(place.zone.name)",
                coordinate: place.coordinate,
                notes: String(localized: "\(place.summary)\n\nDa About Napoli"),
                url: mapsURL(title: place.title, latitude: place.latitude, longitude: place.longitude)
            )
        }
        let scheduled = (try? context.fetch(FetchDescriptor<ScheduledEvent>())) ?? []
        for item in scheduled {
            guard let event = events.event(id: item.eventID), wanted(item.phoneEventID, event.start) else { continue }
            item.phoneEventID = upsertOnPhone(event, existingID: item.phoneEventID, places: places, phone: phone)
        }
    }

    // MARK: - Aiuti

    private static func upsertOnPhone(_ event: CityEvent, existingID: String?, places: PlaceStore, phone: PhoneCalendar) -> String? {
        let place = event.placeID.flatMap { places.place(id: $0) }
        let location = place.map { "\($0.title), \($0.zone.name)" } ?? event.address
        let coordinate = place?.coordinate ?? event.coordinate
        return phone.upsert(
            existingID: existingID,
            title: event.title,
            start: event.start,
            end: event.endDate,
            location: location,
            coordinate: coordinate,
            notes: String(localized: "\(event.summary)\n\nDa About Napoli"),
            url: event.url ?? coordinate.flatMap { mapsURL(title: event.title, latitude: $0.latitude, longitude: $0.longitude) }
        )
    }

    /// Link ad Apple Mappe, da mettere nell'evento sull'iPhone.
    static func mapsURL(title: String, latitude: Double, longitude: Double) -> URL? {
        var components = URLComponents(string: "https://maps.apple.com/")
        components?.queryItems = [
            URLQueryItem(name: "ll", value: "\(latitude),\(longitude)"),
            URLQueryItem(name: "q", value: title)
        ]
        return components?.url
    }
}
