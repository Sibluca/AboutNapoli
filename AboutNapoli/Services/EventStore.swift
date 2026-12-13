import Foundation
import Observation

/// Loads the fixed-time events from `events.json` in the app bundle; in English with `events_en.json`.
/// The file may be empty: Elenco shows "Eventi in arrivo" only when there are some.
@Observable
final class EventStore {
    private(set) var events: [CityEvent] = []

    init() {
        guard let url = Bundle.main.url(forResource: "events", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        do {
            let english: [String: EventTranslation] = ContentTranslations.load("events_en")
            events = try decoder.decode([CityEvent].self, from: data)
                .map { $0.translated(english[$0.id]) }
                .sorted { $0.start < $1.start }
        } catch {
            print("⚠️ Could not read events.json: \(error)")
        }
    }

    /// Sample events for Xcode previews.
    init(events: [CityEvent]) {
        self.events = events.sorted { $0.start < $1.start }
    }

    /// The event with this id, if any.
    func event(id: String) -> CityEvent? {
        events.first { $0.id == id }
    }

    /// Events not over yet, the closest first.
    func upcoming(now: Date = .now) -> [CityEvent] {
        events.filter { $0.endDate > now }
    }

    /// Upcoming events at one of our places (places with a fixed day and time).
    func upcoming(at placeID: String, now: Date = .now) -> [CityEvent] {
        upcoming(now: now).filter { $0.placeID == placeID }
    }
}
