import Foundation
import Observation

/// Carica gli eventi a orario fisso da `events.json` (nel bundle dell'app).
/// Il file può essere vuoto: l'Elenco mostra "Eventi in arrivo" solo quando ce ne sono.
@Observable
final class EventStore {
    private(set) var events: [CityEvent] = []

    init(bundle: Bundle = .main, resource: String = "events") {
        guard let url = bundle.url(forResource: resource, withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        do {
            let english: [String: EventTranslation] = ContentTranslations.load(resource + "_en", bundle: bundle)
            events = try decoder.decode([CityEvent].self, from: data)
                .map { $0.translated(english[$0.id]) }
                .sorted { $0.start < $1.start }
        } catch {
            print("⚠️ Errore nel leggere \(resource).json: \(error)")
        }
    }

    init(events: [CityEvent]) {
        self.events = events.sorted { $0.start < $1.start }
    }

    func event(id: String) -> CityEvent? {
        events.first { $0.id == id }
    }

    /// Eventi non ancora finiti, dal più vicino.
    func upcoming(now: Date = .now) -> [CityEvent] {
        events.filter { $0.endDate > now }
    }

    /// Prossimi appuntamenti in un nostro posto (luoghi con giorno e ora fissi).
    func upcoming(at placeID: String, now: Date = .now) -> [CityEvent] {
        upcoming(now: now).filter { $0.placeID == placeID }
    }
}
