import Foundation

/// English texts of a place, read from `places_en.json` (same `id` as in `places.json`).
/// Whatever is missing stays in Italian.
struct PlaceTranslation: Codable {
    var title: String?
    var summary: String?
    var history: String?
    var hoursText: String?
    var hoursNote: String?
    var price: String?
    var wheelchairNote: String?
}

/// English texts of an event, read from `events_en.json`.
struct EventTranslation: Codable {
    var title: String?
    var summary: String?
    var address: String?
}

/// Reads a translation file (`[id: texts]`) from the bundle, only when the app runs in English.
enum ContentTranslations {
    /// The translations in `<resource>.json`, keyed by id; empty in Italian or when the file is missing.
    static func load<T: Decodable>(_ resource: String) -> [String: T] {
        guard AppLanguage.isEnglish,
              let url = Bundle.main.url(forResource: resource, withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [:] }
        do {
            return try JSONDecoder().decode([String: T].self, from: data)
        } catch {
            print("⚠️ Could not read \(resource).json: \(error)")
            return [:]
        }
    }
}

extension Place {
    /// The place with the English texts that exist in `t`.
    func translated(_ t: PlaceTranslation?) -> Place {
        guard let t else { return self }
        var info = info
        if let text = t.hoursText { info?.hoursText = text }
        if let text = t.hoursNote { info?.hoursNote = text }
        if let text = t.price { info?.price = text }
        if let text = t.wheelchairNote { info?.wheelchairNote = text }
        return Place(id: id, title: t.title ?? title, category: category, zone: zone, minutes: minutes,
                     summary: t.summary ?? summary, history: t.history ?? history,
                     latitude: latitude, longitude: longitude, icon: icon, symbol: symbol,
                     hiddenGem: hiddenGem, info: info)
    }
}

extension CityEvent {
    /// The event with the English texts that exist in `t`.
    func translated(_ t: EventTranslation?) -> CityEvent {
        guard let t else { return self }
        return CityEvent(id: id, title: t.title ?? title, summary: t.summary ?? summary, start: start, end: end,
                         placeID: placeID, address: t.address ?? address,
                         latitude: latitude, longitude: longitude, url: url)
    }
}
