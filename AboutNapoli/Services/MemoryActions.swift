import Foundation
import SwiftData
import CoreLocation

/// Adding, moving and deleting memories keeps the database and the files on the phone aligned.
/// Every screen goes through here.
@MainActor
enum MemoryActions {

    /// Saves the photos just copied. With an empty `day` each photo keeps the date it was shot.
    @discardableResult
    static func add(_ imports: [MemoryFiles.Imported], subject: MemorySubject, day: Date?, context: ModelContext) -> [PhotoMemory] {
        let now = Date.now
        let memories = imports.enumerated().map { index, item in
            PhotoMemory(
                fileName: item.fileName,
                subject: subject,
                takenAt: date(item.takenAt, on: day),
                // Same order as the selection, even when the shot date is missing.
                addedAt: now.addingTimeInterval(Double(index) / 1000),
                pixelWidth: item.width,
                pixelHeight: item.height
            )
        }
        memories.forEach(context.insert)
        try? context.save()
        return memories
    }

    /// Moves the memories to another subject and, if given, to another day (the time stays the same).
    static func move(_ memories: [PhotoMemory], to subject: MemorySubject, day: Date?) {
        defer { try? memories.first?.modelContext?.save() }
        for memory in memories {
            memory.subject = subject
            if let day, !Calendar.current.isDate(memory.takenAt, inSameDayAs: day) {
                memory.takenAt = date(memory.takenAt, on: day, keepTime: true)
            }
        }
    }

    /// Deletes the memories and their files. The originals in the Photos library are not touched.
    /// Saved right away: a memory without a file must not come back at the next launch.
    static func delete(_ memories: [PhotoMemory], context: ModelContext) {
        let files = memories.map(\.fileName)
        memories.forEach(context.delete)
        try? context.save()
        files.forEach(MemoryFiles.delete)
    }

    /// Photos copied but not saved (sheet cancelled): delete the files.
    static func discard(_ imports: [MemoryFiles.Imported]) {
        imports.forEach { MemoryFiles.delete($0.fileName) }
    }

    /// Clean-up at launch (no copy in progress): removes memories without a file and files without a memory,
    /// for example after an interruption in the middle of a copy.
    static func tidyUp(context: ModelContext) {
        let fileManager = FileManager.default
        guard let memories = try? context.fetch(FetchDescriptor<PhotoMemory>()) else { return }
        let stored = Set((try? fileManager.contentsOfDirectory(atPath: MemoryFiles.directory.path(percentEncoded: false))) ?? [])
        let missing = memories.filter { !stored.contains($0.fileName) }

        // Caution: if no memory finds its file but the folder is not empty, something is off. Touch nothing.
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

    // MARK: - Helpers

    /// The date to save: the shot date if it falls on the chosen day, otherwise the chosen day.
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

/// A place proposed for some photos, with the reason.
struct MemorySuggestion: Identifiable {
    let subject: MemorySubject
    let reason: String
    var id: MemorySubject { subject }
}

/// Guesses which place some photos belong to: where they were shot, where you were that day,
/// what you had in the calendar. Everything happens on the phone.
enum MemorySuggester {
    /// Maximum distance between the shot and the place.
    static let nearbyRadius: CLLocationDistance = 350

    /// Up to five subjects for photos shot at `coordinate` on `day`, the most likely first.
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
