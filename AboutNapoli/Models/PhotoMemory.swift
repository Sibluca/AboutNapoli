import Foundation
import SwiftData

/// Una foto ricordo. Il file sta nella memoria dell'app (`MemoryFiles`), qui ci sono solo
/// il nome del file, a cosa è collegata (un posto, un itinerario o nessuno) e il giorno.
@Model
final class PhotoMemory {
    @Attribute(.unique) var id: UUID
    /// Nome del file dentro la cartella dei ricordi (mai un percorso completo: cambia a ogni aggiornamento).
    var fileName: String
    var placeID: String?
    /// Zona dell'itinerario di Pulcì (`Zone.rawValue`), se la foto è di un giro.
    var itineraryZone: String?
    /// Quando è stata scattata (o il giorno scelto dalla persona).
    var takenAt: Date
    var addedAt: Date
    var pixelWidth: Int
    var pixelHeight: Int

    init(
        id: UUID = UUID(),
        fileName: String,
        subject: MemorySubject,
        takenAt: Date,
        addedAt: Date = .now,
        pixelWidth: Int,
        pixelHeight: Int
    ) {
        self.id = id
        self.fileName = fileName
        self.placeID = subject.placeID
        self.itineraryZone = subject.itineraryZone
        self.takenAt = takenAt
        self.addedAt = addedAt
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
    }

    var subject: MemorySubject {
        get { MemorySubject(placeID: placeID, itineraryZone: itineraryZone) }
        set {
            placeID = newValue.placeID
            itineraryZone = newValue.itineraryZone
        }
    }

    var day: Date { Calendar.current.startOfDay(for: takenAt) }
}

/// A cosa è legato un ricordo.
enum MemorySubject: Hashable {
    case place(String)
    case itinerary(Zone)
    /// Nessun posto in particolare: "In giro per Napoli".
    case city

    init(placeID: String?, itineraryZone: String?) {
        if let placeID {
            self = .place(placeID)
        } else if let raw = itineraryZone, let zone = Zone(rawValue: raw) {
            self = .itinerary(zone)
        } else {
            self = .city
        }
    }

    var placeID: String? {
        if case .place(let id) = self { return id }
        return nil
    }

    var itineraryZone: String? {
        if case .itinerary(let zone) = self { return zone.rawValue }
        return nil
    }

    /// "Cimitero delle Fontanelle", "Itinerario alla Sanità", "In giro per Napoli".
    func title(in store: PlaceStore) -> String {
        switch self {
        case .place(let id): store.place(id: id)?.title ?? String(localized: "Posto non più in elenco")
        case .itinerary(let zone): String(localized: "Itinerario \(zone.inPhrase)")
        case .city: String(localized: "In giro per Napoli")
        }
    }
}

/// Un gruppo di ricordi: un soggetto in un giorno ("Cimitero delle Fontanelle · 5 dicembre")
/// oppure, con `day` vuoto, tutte le foto di quel soggetto.
struct MemoryAlbumKey: Hashable {
    let subject: MemorySubject
    var day: Date? = nil

    func contains(_ memory: PhotoMemory) -> Bool {
        guard memory.subject == subject else { return false }
        guard let day else { return true }
        return Calendar.current.isDate(memory.takenAt, inSameDayAs: day)
    }
}
