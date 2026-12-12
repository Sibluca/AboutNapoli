import Foundation
import SwiftData
import CoreLocation

/// Aggiungere, spostare ed eliminare ricordi tiene allineati il database e i file sul telefono.
/// Tutte le schermate passano da qui.
@MainActor
enum MemoryActions {

    /// Salva le foto appena copiate. Con `day` vuoto ogni foto tiene la data del suo scatto.
    @discardableResult
    static func add(_ imports: [MemoryFiles.Imported], subject: MemorySubject, day: Date?, context: ModelContext) -> [PhotoMemory] {
        let now = Date.now
        let memories = imports.enumerated().map { index, item in
            PhotoMemory(
                fileName: item.fileName,
                subject: subject,
                takenAt: date(item.takenAt, on: day),
                // Stesso ordine della selezione anche quando manca la data dello scatto.
                addedAt: now.addingTimeInterval(Double(index) / 1000),
                pixelWidth: item.width,
                pixelHeight: item.height
            )
        }
        memories.forEach(context.insert)
        try? context.save()
        return memories
    }

    /// Sposta i ricordi su un altro posto e, se indicato, su un altro giorno (l'ora resta quella).
    static func move(_ memories: [PhotoMemory], to subject: MemorySubject, day: Date?) {
        defer { try? memories.first?.modelContext?.save() }
        for memory in memories {
            memory.subject = subject
            if let day, !Calendar.current.isDate(memory.takenAt, inSameDayAs: day) {
                memory.takenAt = date(memory.takenAt, on: day, keepTime: true)
            }
        }
    }

    /// Elimina i ricordi e i loro file. Gli originali nella libreria Foto non vengono toccati.
    /// Si salva subito: un ricordo senza file non deve tornare al prossimo avvio.
    static func delete(_ memories: [PhotoMemory], context: ModelContext) {
        let files = memories.map(\.fileName)
        memories.forEach(context.delete)
        try? context.save()
        files.forEach(MemoryFiles.delete)
    }

    /// Foto copiate ma non salvate (foglio annullato): via i file.
    static func discard(_ imports: [MemoryFiles.Imported]) {
        imports.forEach { MemoryFiles.delete($0.fileName) }
    }

    /// Riordino all'avvio (nessuna copia in corso): via i ricordi senza file e i file senza ricordo,
    /// per esempio dopo un'interruzione a metà di una copia.
    static func tidyUp(context: ModelContext) {
        let fileManager = FileManager.default
        guard let memories = try? context.fetch(FetchDescriptor<PhotoMemory>()) else { return }
        let stored = Set((try? fileManager.contentsOfDirectory(atPath: MemoryFiles.directory.path(percentEncoded: false))) ?? [])
        let missing = memories.filter { !stored.contains($0.fileName) }

        // Prudenza: se nessun ricordo trova il suo file ma la cartella non è vuota, qualcosa non torna. Non si tocca niente.
        let photoFiles = stored.subtracting([MemoryFiles.thumbnailsDirectory.lastPathComponent])
        if !memories.isEmpty && missing.count == memories.count && !photoFiles.isEmpty { return }

        if !missing.isEmpty {
            missing.forEach(context.delete)
            try? context.save()
        }

        let used = Set(memories.map(\.fileName)).subtracting(missing.map(\.fileName))
        for name in photoFiles where !used.contains(name) {
            MemoryFiles.delete(name)
        }
        let usedThumbnails = Set(used.map { MemoryFiles.thumbnailURL(for: $0).lastPathComponent })
        let thumbnails = (try? fileManager.contentsOfDirectory(atPath: MemoryFiles.thumbnailsDirectory.path(percentEncoded: false))) ?? []
        for name in thumbnails where !usedThumbnails.contains(name) {
            try? fileManager.removeItem(at: MemoryFiles.thumbnailsDirectory.appending(path: name))
        }
    }

    // MARK: - Aiuti

    /// La data da salvare: quella dello scatto se cade nel giorno scelto, altrimenti il giorno scelto.
    static func date(_ taken: Date?, on day: Date?, keepTime: Bool = false) -> Date {
        let calendar = Calendar.current
        guard let day else { return taken ?? .now }
        if let taken, calendar.isDate(taken, inSameDayAs: day) { return taken }
        let start = calendar.startOfDay(for: day)
        if keepTime, let taken {
            let parts = calendar.dateComponents([.hour, .minute, .second], from: taken)
            return calendar.date(byAdding: parts, to: start) ?? start
        }
        return calendar.date(bySettingHour: 12, minute: 0, second: 0, of: start) ?? start
    }
}

/// Un posto proposto per delle foto, con il perché.
struct MemorySuggestion: Identifiable, Hashable {
    let subject: MemorySubject
    let reason: String
    var id: MemorySubject { subject }
}

/// Indovina a quale posto appartengono delle foto: dove sono state scattate, dove sei stato quel giorno,
/// cosa avevi in calendario. Tutto avviene sul telefono.
enum MemorySuggester {
    /// Distanza massima tra lo scatto e il posto.
    static let nearbyRadius: CLLocationDistance = 350

    static func suggestions(
        coordinate: CLLocationCoordinate2D?,
        day: Date?,
        store: PlaceStore,
        visits: [VisitedPlace],
        saved: [SavedPlace],
        now: Date = .now
    ) -> [MemorySuggestion] {
        var result: [MemorySuggestion] = []
        func add(_ placeID: String, _ reason: String) {
            guard store.place(id: placeID) != nil, !result.contains(where: { $0.subject == .place(placeID) }) else { return }
            result.append(MemorySuggestion(subject: .place(placeID), reason: reason))
        }

        if let coordinate {
            let shot = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
            store.places
                .map { ($0, $0.location.distance(from: shot)) }
                .filter { $0.1 <= nearbyRadius }
                .sorted { $0.1 < $1.1 }
                .prefix(2)
                .forEach { add($0.0.id, String(localized: "Le foto sono state scattate qui vicino")) }
        }

        let calendar = Calendar.current
        if let day {
            visits.filter { calendar.isDate($0.visitedAt, inSameDayAs: day) }
                .sorted { $0.visitedAt > $1.visitedAt }
                .forEach { add($0.placeID, String(localized: "Ci sei stato quel giorno")) }
            saved.filter { $0.scheduledDate.map { calendar.isDate($0, inSameDayAs: day) } ?? false }
                .forEach { add($0.placeID, String(localized: "Era in calendario quel giorno")) }
        }

        if let weekAgo = calendar.date(byAdding: .day, value: -7, to: now) {
            visits.filter { $0.visitedAt >= weekAgo }
                .sorted { $0.visitedAt > $1.visitedAt }
                .prefix(3)
                .forEach { add($0.placeID, String(localized: "Visitato \(DateFormatting.relativeDay($0.visitedAt, now: now))")) }
        }

        return Array(result.prefix(5))
    }
}
