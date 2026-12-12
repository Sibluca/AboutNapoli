import Foundation

/// Testi inglesi di un posto, letti da `places_en.json` (stesso `id` di `places.json`).
/// Quello che manca resta in italiano.
struct PlaceTranslation: Codable {
    var title: String?
    var summary: String?
    var history: String?
    var hoursText: String?
    var hoursNote: String?
    var price: String?
    var wheelchairNote: String?
}

/// Testi inglesi di un evento, letti da `events_en.json`.
struct EventTranslation: Codable {
    var title: String?
    var summary: String?
    var address: String?
}

/// Legge un file di traduzioni (`[id: testi]`) dal bundle, solo quando l'app è in inglese.
enum ContentTranslations {
    static func load<T: Decodable>(_ resource: String, bundle: Bundle = .main) -> [String: T] {
        guard AppLanguage.isEnglish,
              let url = bundle.url(forResource: resource, withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [:] }
        do {
            return try JSONDecoder().decode([String: T].self, from: data)
        } catch {
            print("⚠️ Errore nel leggere \(resource).json: \(error)")
            return [:]
        }
    }
}

extension Place {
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
    func translated(_ t: EventTranslation?) -> CityEvent {
        guard let t else { return self }
        return CityEvent(id: id, title: t.title ?? title, summary: t.summary ?? summary, start: start, end: end,
                         placeID: placeID, address: t.address ?? address,
                         latitude: latitude, longitude: longitude, url: url)
    }
}
