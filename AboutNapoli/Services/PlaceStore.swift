import Foundation
import Observation

/// Loads the places from `places.json` in the app bundle; in English with the texts of `places_en.json`.
@Observable
final class PlaceStore {
    private(set) var places: [Place] = []
    private var byID: [String: Place] = [:]

    init() {
        guard let url = Bundle.main.url(forResource: "places", withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            print("⚠️ places.json not found: check that it is in the app target")
            return
        }
        do {
            let english: [String: PlaceTranslation] = ContentTranslations.load("places_en")
            places = try JSONDecoder().decode([Place].self, from: data).map { $0.translated(english[$0.id]) }
            byID = Dictionary(places.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        } catch {
            print("⚠️ Could not read places.json: \(error)")
        }
    }

    /// The place with this id, if any.
    func place(id: String) -> Place? {
        byID[id]
    }
}
