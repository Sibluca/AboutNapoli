import Foundation
import EventKit
import CoreLocation
import Observation
import UIKit
import SwiftUI

/// The iPhone calendar. The app's outings go into the «About Napoli» calendar
/// (created the first time) and are updated or removed when you move or remove them in the app.
/// It needs full access to calendars: iOS asks for it with the first outing added.
@MainActor
@Observable
final class PhoneCalendar {
    private let store = EKEventStore()
    private(set) var status: EKAuthorizationStatus

    /// The person wants the outings on the iPhone too. Switched off at the bottom of Elenco.
    var isSyncOn: Bool {
        didSet { UserDefaults.standard.set(isSyncOn, forKey: Keys.sync) }
    }

    /// `UserDefaults` keys.
    private enum Keys {
        static let sync = "phoneCalendarSync"
        static let calendarID = "phoneCalendarID"
    }

    init() {
        status = EKEventStore.authorizationStatus(for: .event)
        isSyncOn = UserDefaults.standard.object(forKey: Keys.sync) as? Bool ?? true
    }

    var hasAccess: Bool { status == .fullAccess }
    var canAsk: Bool { status == .notDetermined }
    /// Denied, restricted or write-only: the person has to go through Settings.
    var needsSettings: Bool { !hasAccess && !canAsk }
    /// Syncing right now: switch on and permission given.
    var isActive: Bool { isSyncOn && hasAccess }

    /// Reads the permission again (it may have changed in Settings).
    func refreshStatus() {
        status = EKEventStore.authorizationStatus(for: .event)
    }

    /// Asks for full access (iOS shows the prompt only the first time).
    @discardableResult
    func requestAccess() async -> Bool {
        let granted = (try? await store.requestFullAccessToEvents()) ?? false
        refreshStatus()
        return granted
    }

    /// Before writing: if the switch is on and permission was never asked, asks for it.
    func prepare() async -> Bool {
        guard isSyncOn else { return false }
        if canAsk { await requestAccess() }
        return hasAccess
    }

    /// Creates or updates the event on the iPhone. Returns its identifier.
    func upsert(
        existingID: String?,
        title: String,
        start: Date,
        end: Date,
        location: String?,
        coordinate: CLLocationCoordinate2D?,
        notes: String?,
        url: URL?
    ) -> String? {
        guard hasAccess, let calendar = appCalendar() else { return nil }
        let event = existingID.flatMap { store.event(withIdentifier: $0) } ?? EKEvent(eventStore: store)
        if event.calendar == nil { event.calendar = calendar }
        event.title = title
        event.startDate = start
        event.endDate = end
        event.notes = notes
        event.url = url
        if let location {
            let structured = EKStructuredLocation(title: location)
            if let coordinate {
                structured.geoLocation = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
            }
            event.structuredLocation = structured
        }
        do {
            try store.save(event, span: .thisEvent, commit: true)
            return event.eventIdentifier
        } catch {
            return nil
        }
    }

    /// Removes the event from the iPhone (if it still exists).
    func remove(_ id: String?) {
        guard hasAccess, let id, let event = store.event(withIdentifier: id) else { return }
        try? store.remove(event, span: .thisEvent, commit: true)
    }

    /// The «About Napoli» calendar; when missing it is created (on iCloud first, then on the phone).
    private func appCalendar() -> EKCalendar? {
        if let id = UserDefaults.standard.string(forKey: Keys.calendarID),
           let calendar = store.calendar(withIdentifier: id) {
            return calendar
        }
        let calendar = EKCalendar(for: .event, eventStore: store)
        calendar.title = String(localized: "About Napoli")
        calendar.cgColor = UIColor(Color(hex: Theme.brandHex)).cgColor
        let sources = store.sources
        calendar.source = sources.first { $0.sourceType == .calDAV && $0.title == "iCloud" }
            ?? sources.first { $0.sourceType == .local }
            ?? store.defaultCalendarForNewEvents?.source
        guard calendar.source != nil else { return store.defaultCalendarForNewEvents }
        do {
            try store.saveCalendar(calendar, commit: true)
            UserDefaults.standard.set(calendar.calendarIdentifier, forKey: Keys.calendarID)
            return calendar
        } catch {
            return store.defaultCalendarForNewEvents
        }
    }
}
