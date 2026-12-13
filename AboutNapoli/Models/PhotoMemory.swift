import Foundation
import SwiftData

/// A memory photo. The file lives in the app's storage (`MemoryFiles`); here there are only
/// the file name, what it belongs to (a place, a tour or nothing) and the day.
@Model
final class PhotoMemory {
    @Attribute(.unique) var id: UUID
    /// File name inside the memories folder (never a full path: that changes with every update).
    var fileName: String
    var placeID: String?
    /// Zone of the Pulcì tour (`Zone.rawValue`), if the photo belongs to a tour.
    var itineraryZone: String?
    /// When it was taken (or the day the person chose).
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

    /// What the photo belongs to, stored in the two optional columns above.
    var subject: MemorySubject {
        get { MemorySubject(placeID: placeID, itineraryZone: itineraryZone) }
        set {
            placeID = newValue.placeID
            itineraryZone = newValue.itineraryZone
        }
    }

    /// Start of the day it was taken.
    var day: Date { Calendar.current.startOfDay(for: takenAt) }

    /// "1 foto", "12 foto".
    static func countLabel(_ count: Int) -> String {
        count == 1 ? String(localized: "1 foto") : String(localized: "\(count) foto")
    }
}

/// What a memory belongs to.
enum MemorySubject: Hashable {
    case place(String)
    case itinerary(Zone)
    /// No particular place: "In giro per Napoli".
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

/// A group of memories: one subject on one day ("Cimitero delle Fontanelle · 5 dicembre")
/// or, with an empty `day`, all the photos of that subject.
struct MemoryAlbumKey: Hashable {
    let subject: MemorySubject
    var day: Date? = nil

    /// Whether the memory belongs to this group.
    func contains(_ memory: PhotoMemory) -> Bool {
        guard memory.subject == subject else { return false }
        guard let day else { return true }
        return Calendar.current.isDate(memory.takenAt, inSameDayAs: day)
    }
}
