import Foundation
import Observation

/// Carica i posti da `places.json` (nel bundle dell'app).
@Observable
final class PlaceStore {
    private(set) var places: [Place] = []
    private var byID: [String: Place] = [:]

    init(bundle: Bundle = .main, resource: String = "places") {
        guard let url = bundle.url(forResource: resource, withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            print("⚠️ \(resource).json non trovato: controlla che sia nel target dell'app")
            return
        }
        do {
            load(try JSONDecoder().decode([Place].self, from: data))
        } catch {
            print("⚠️ Errore nel leggere \(resource).json: \(error)")
        }
    }

    init(places: [Place]) {
        load(places)
    }

    private func load(_ places: [Place]) {
        self.places = places
        byID = Dictionary(places.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    func place(id: String) -> Place? {
        byID[id]
    }
}
