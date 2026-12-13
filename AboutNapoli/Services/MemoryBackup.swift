import Foundation
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// A copy of the memories outside the app: the photos are only on this iPhone and are lost if the app is deleted.
/// The copy is a normal folder (in Files, on iCloud Drive, on a USB stick…) with the photos, named by day
/// and place, and `ricordi.json` with the place, tour and date of each. "Riprendi" brings them all back.
enum MemoryBackup {
    /// The file that describes the copy. The Italian name is part of the copy format: copies saved earlier use it.
    static let manifestName = "ricordi.json"

    /// One photo in `ricordi.json`.
    struct Entry: Codable {
        let id: UUID
        let file: String
        let placeID: String?
        let itineraryZone: String?
        let takenAt: Date
        let addedAt: Date
        let width: Int
        let height: Int
    }

    /// The content of `ricordi.json`.
    struct Manifest: Codable {
        var version = 1
        let exportedAt: Date
        let memories: [Entry]
    }

    /// The folder is not a copy of the memories.
    enum BackupError: LocalizedError {
        case notACopy

        var errorDescription: String? {
            switch self {
            case .notACopy: String(localized: "In questa cartella non c'è una copia dei Ricordi (manca ricordi.json).")
            }
        }
    }

    // MARK: - Save

    /// The folder to save. `title` gives the photos a readable name ("2026-12-07 Castel dell'Ovo 2.heic").
    static func folder(for memories: [PhotoMemory], title: (PhotoMemory) -> String) throws -> FileWrapper {
        var children: [String: FileWrapper] = [:]
        var entries: [Entry] = []
        var used: Set<String> = []
        let day = DateFormatter()
        day.locale = Locale(identifier: "en_US_POSIX")
        day.dateFormat = "yyyy-MM-dd"

        for memory in memories.sorted(by: { $0.takenAt < $1.takenAt }) {
            let source = MemoryFiles.url(for: memory.fileName)
            guard FileManager.default.fileExists(atPath: source.path) else { continue }
            let ext = (memory.fileName as NSString).pathExtension
            let base = String(localized: "\(day.string(from: memory.takenAt)) \(safe(title(memory)))")
            var name = "\(base).\(ext)"
            var counter = 2
            while used.contains(name) {
                name = "\(base) \(counter).\(ext)"
                counter += 1
            }
            used.insert(name)

            let wrapper = try FileWrapper(url: source, options: [])
            wrapper.preferredFilename = name
            children[name] = wrapper
            entries.append(Entry(
                id: memory.id, file: name, placeID: memory.placeID, itineraryZone: memory.itineraryZone,
                takenAt: memory.takenAt, addedAt: memory.addedAt, width: memory.pixelWidth, height: memory.pixelHeight
            ))
        }

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let manifest = try encoder.encode(Manifest(exportedAt: .now, memories: entries))
        let manifestWrapper = FileWrapper(regularFileWithContents: manifest)
        manifestWrapper.preferredFilename = manifestName
        children[manifestName] = manifestWrapper
        return FileWrapper(directoryWithFileWrappers: children)
    }

    /// No characters that file systems dislike.
    private static func safe(_ text: String) -> String {
        let banned = CharacterSet(charactersIn: "/\\:?%*|\"<>")
        return text.components(separatedBy: banned).joined(separator: "-").trimmingCharacters(in: .whitespaces)
    }

    // MARK: - Restore

    /// Reads the copy: the memories that are not in the app yet, with the file to take each photo back from.
    /// File work: call it off the main thread, with access to the folder already open.
    static func read(from folder: URL, skipping existing: Set<UUID>) throws -> [(entry: Entry, fileName: String)] {
        let manifestURL = folder.appending(path: manifestName)
        guard let data = try? Data(contentsOf: manifestURL) else { throw BackupError.notACopy }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let manifest = try decoder.decode(Manifest.self, from: data)

        var restored: [(Entry, String)] = []
        for entry in manifest.memories where !existing.contains(entry.id) {
            let source = folder.appending(path: entry.file)
            guard FileManager.default.fileExists(atPath: source.path),
                  let fileName = try? MemoryFiles.adopt(fileAt: source) else { continue }
            restored.append((entry, fileName))
        }
        return restored
    }

    /// Puts the memories read from the copy back into the app's library.
    @MainActor
    static func insert(_ restored: [(entry: Entry, fileName: String)], into context: ModelContext) {
        for (entry, fileName) in restored {
            let memory = PhotoMemory(
                id: entry.id,
                fileName: fileName,
                subject: MemorySubject(placeID: entry.placeID, itineraryZone: entry.itineraryZone),
                takenAt: entry.takenAt,
                addedAt: entry.addedAt,
                pixelWidth: entry.width,
                pixelHeight: entry.height
            )
            context.insert(memory)
        }
        try? context.save()
    }
}

/// The memories folder for "Salva una copia in File".
struct MemoriesFolder: FileDocument {
    static var readableContentTypes: [UTType] { [.folder] }

    // FileWrapper is not Sendable: the folder is prepared and saved once, without crossing threads.
    nonisolated(unsafe) let wrapper: FileWrapper

    init(wrapper: FileWrapper) {
        self.wrapper = wrapper
    }

    init(configuration: ReadConfiguration) throws {
        wrapper = configuration.file
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        wrapper
    }
}
