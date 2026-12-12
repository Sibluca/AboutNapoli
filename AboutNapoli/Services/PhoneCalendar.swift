import Foundation
import EventKit
import CoreLocation
import Observation
import UIKit
import SwiftUI

/// Il calendario dell'iPhone. Le uscite dell'app finiscono nel calendario «About Napoli»
/// (creato la prima volta) e si aggiornano o spariscono quando le sposti o le togli nell'app.
/// Serve l'accesso completo ai calendari: iOS lo chiede alla prima uscita aggiunta.
@MainActor
@Observable
final class PhoneCalendar {
    private let store = EKEventStore()
    private(set) var status: EKAuthorizationStatus

    /// La persona vuole le uscite anche sull'iPhone. Si spegne in fondo all'Elenco.
    var isSyncOn: Bool {
        didSet { UserDefaults.standard.set(isSyncOn, forKey: Keys.sync) }
    }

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
    /// Negato, limitato o solo scrittura: serve passare dalle Impostazioni.
    var needsSettings: Bool { !hasAccess && !canAsk }
    /// Si sincronizza adesso: interruttore acceso e permesso dato.
    var isActive: Bool { isSyncOn && hasAccess }

    func refreshStatus() {
        status = EKEventStore.authorizationStatus(for: .event)
    }

    /// Chiede l'accesso completo (la richiesta di iOS compare solo la prima volta).
    @discardableResult
    func requestAccess() async -> Bool {
        let granted = (try? await store.requestFullAccessToEvents()) ?? false
        refreshStatus()
        return granted
    }

    /// Prima di scrivere: se l'interruttore è acceso e il permesso non è ancora stato chiesto, lo chiede.
    func prepare() async -> Bool {
        guard isSyncOn else { return false }
        if canAsk { await requestAccess() }
        return hasAccess
    }

    /// Crea o aggiorna l'evento sull'iPhone. Restituisce il suo identificativo.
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

    /// Toglie l'evento dall'iPhone (se esiste ancora).
    func remove(_ id: String?) {
        guard hasAccess, let id, let event = store.event(withIdentifier: id) else { return }
        try? store.remove(event, span: .thisEvent, commit: true)
    }

    /// Il calendario «About Napoli»; se non c'è lo crea (prima su iCloud, poi sul telefono).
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
