import Foundation
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Una copia dei Ricordi fuori dall'app: le foto restano solo su questo iPhone e, se si cancella l'app, si perdono.
/// La copia è una cartella normale (in File, su iCloud Drive, su una chiavetta…) con le foto, chiamate con giorno
/// e posto, e `ricordi.json` con posto, giro e data di ciascuna. Con "Riprendi" tornano tutte nell'app.
enum MemoryBackup {
    static let manifestName = "ricordi.json"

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

    struct Manifest: Codable {
        var version = 1
        let exportedAt: Date
        let memories: [Entry]
    }

    enum BackupError: LocalizedError {
        case notACopy

        var errorDescription: String? {
            switch self {
            case .notACopy: String(localized: "In questa cartella non c'è una copia dei Ricordi (manca ricordi.json).")
            }
        }
    }

    // MARK: - Salvare

    /// La cartella da salvare. `title` dà il nome leggibile alle foto ("2026-12-07 Castel dell'Ovo 2.heic").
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

    /// Niente caratteri che i file system non amano.
    private static func safe(_ text: String) -> String {
        let banned = CharacterSet(charactersIn: "/\\:?%*|\"<>")
        return text.components(separatedBy: banned).joined(separator: "-").trimmingCharacters(in: .whitespaces)
    }

    // MARK: - Riprendere

    /// Legge la copia: i ricordi che non ci sono già, con il file da cui riprendere la foto.
    /// Lavoro sui file: chiamala fuori dal thread principale, con l'accesso alla cartella già aperto.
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

    /// Rimette i ricordi letti nella libreria dell'app.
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

/// La cartella dei Ricordi per "Salva una copia in File".
struct MemoriesFolder: FileDocument {
    static var readableContentTypes: [UTType] { [.folder] }

    // FileWrapper non è Sendable: la cartella si prepara e si salva una volta sola, senza passaggi tra thread.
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
