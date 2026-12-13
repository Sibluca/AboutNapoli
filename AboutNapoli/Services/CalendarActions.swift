import Foundation
import SwiftData

/// Adding, moving and removing outings keeps three things aligned: the app's calendar,
/// the reminder the day before and the iPhone calendar. Every screen goes through here.
@MainActor
enum CalendarActions {

    // MARK: - Places

    /// Puts (or moves) a saved place in the calendar.
    static func schedule(_ item: SavedPlace, place: Place, at date: Date, phone: PhoneCalendar) async {
        ReminderScheduler.cancel(item.notificationID)
        item.scheduledDate = date
        item.notificationID = await ReminderScheduler.scheduleReminder(title: place.title, key: place.id, visitDate: date)
        if await phone.prepare() {
            item.phoneEventID = upsertOnPhone(place, at: date, existingID: item.phoneEventID, phone: phone)
        }
    }

    /// Takes the place off the calendar (it stays among the saved places).
    static func unschedule(_ item: SavedPlace, phone: PhoneCalendar) {
        ReminderScheduler.cancel(item.notificationID)
        phone.remove(item.phoneEventID)
        item.scheduledDate = nil
        item.notificationID = nil
        item.phoneEventID = nil
    }

    /// What it takes to put back a place just removed from the saved ones (the "Annulla" toast).
    struct RemovedSaved {
        let placeID: String
        let savedAt: Date
        let scheduledDate: Date?
    }

    /// Removes the place from the saved ones, together with its reminder and iPhone event.
    /// Returns what was there, so that `restore` can put it back.
    @discardableResult
    static func removeSaved(_ item: SavedPlace, context: ModelContext, phone: PhoneCalendar) -> RemovedSaved {
        let removed = RemovedSaved(placeID: item.placeID, savedAt: item.savedAt, scheduledDate: item.scheduledDate)
        ReminderScheduler.cancel(item.notificationID)
        phone.remove(item.phoneEventID)
        context.delete(item)
        return removed
    }

    /// "Annulla": the place goes back among the saved ones, in its position in the list, with its outing,
    /// its reminder and its iPhone event.
    static func restore(_ removed: RemovedSaved, context: ModelContext, places: PlaceStore, phone: PhoneCalendar) async {
        let existing = context.savedPlace(id: removed.placeID)
        let item = existing ?? SavedPlace(placeID: removed.placeID, savedAt: removed.savedAt)
        if existing == nil { context.insert(item) }
        if let date = removed.scheduledDate, item.scheduledDate == nil, let place = places.place(id: removed.placeID) {
            await schedule(item, place: place, at: date, phone: phone)
        }
    }

    // MARK: - Fixed-time events

    /// Adds an event at its own day and time: nothing to choose.
    static func add(_ event: CityEvent, context: ModelContext, places: PlaceStore, phone: PhoneCalendar) async {
        let existing = context.scheduledEvent(id: event.id)
        let scheduled = existing ?? ScheduledEvent(eventID: event.id)
        if existing == nil { context.insert(scheduled) }

        ReminderScheduler.cancel(scheduled.notificationID)
        scheduled.notificationID = await ReminderScheduler.scheduleReminder(title: event.title, key: event.id, visitDate: event.start)
        if await phone.prepare() {
            scheduled.phoneEventID = upsertOnPhone(event, existingID: scheduled.phoneEventID, places: places, phone: phone)
        }
    }

    /// Removes the event from the app's calendar and from the iPhone.
    static func remove(_ scheduled: ScheduledEvent, context: ModelContext, phone: PhoneCalendar) {
        ReminderScheduler.cancel(scheduled.notificationID)
        phone.remove(scheduled.phoneEventID)
        context.delete(scheduled)
    }

    // MARK: - All together

    /// When syncing is switched on: copies to the iPhone every outing already in the calendar.
    /// With `onlyMissing` it only touches those that never got there (scheduled before the permission
    /// or with syncing off), from today on: this is the catch-up that runs at launch and when permission arrives.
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
            item.phoneEventID = upsertOnPhone(place, at: date, existingID: item.phoneEventID, phone: phone)
        }
        let scheduled = (try? context.fetch(FetchDescriptor<ScheduledEvent>())) ?? []
        for item in scheduled {
            guard let event = events.event(id: item.eventID), wanted(item.phoneEventID, event.start) else { continue }
            item.phoneEventID = upsertOnPhone(event, existingID: item.phoneEventID, places: places, phone: phone)
        }
    }

    // MARK: - Helpers

    /// Creates or updates the iPhone event of a place's outing; it lasts as long as the visit (at least half an hour).
    private static func upsertOnPhone(_ place: Place, at date: Date, existingID: String?, phone: PhoneCalendar) -> String? {
        phone.upsert(
            existingID: existingID,
            title: place.title,
            start: date,
            end: date.addingTimeInterval(TimeInterval(max(place.minutes, 30) * 60)),
            location: "\(place.title), \(place.zone.name)",
            coordinate: place.coordinate,
            notes: String(localized: "\(place.summary)\n\nDa About Napoli"),
            url: mapsURL(title: place.title, latitude: place.latitude, longitude: place.longitude)
        )
    }

    /// Creates or updates the iPhone event of a fixed-time event, placed at our place when it has one.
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

    /// Apple Maps link to put in the iPhone event.
    private static func mapsURL(title: String, latitude: Double, longitude: Double) -> URL? {
        var components = URLComponents(string: "https://maps.apple.com/")
        components?.queryItems = [
            URLQueryItem(name: "ll", value: "\(latitude),\(longitude)"),
            URLQueryItem(name: "q", value: title)
        ]
        return components?.url
    }
}
