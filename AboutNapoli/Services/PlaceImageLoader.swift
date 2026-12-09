import UIKit
import MapKit

/// Immagini dei luoghi. Finché il progetto non ha foto vere, usa una vista Look Around di Apple Mappe
/// vicino alle coordinate del posto. Le immagini restano nella cache del telefono:
/// la seconda volta arrivano subito, anche senza rete.
@MainActor
final class PlaceImageLoader {
    static let shared = PlaceImageLoader()

    private let memory = NSCache<NSString, UIImage>()
    private var running: [String: Task<UIImage?, Never>] = [:]
    private let directory: URL

    private init() {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        directory = caches.appendingPathComponent("LookAround", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        memory.countLimit = 40
    }

    /// L'immagine già pronta in memoria, senza attese.
    func cachedImage(for place: Place) -> UIImage? {
        memory.object(forKey: place.id as NSString)
    }

    /// L'immagine del posto, o `nil` se Look Around non copre quel punto.
    func image(for place: Place) async -> UIImage? {
        if let cached = cachedImage(for: place) { return cached }
        if let task = running[place.id] { return await task.value }

        let task = Task { await self.load(place) }
        running[place.id] = task
        let image = await task.value
        running[place.id] = nil
        if let image { memory.setObject(image, forKey: place.id as NSString) }
        return image
    }

    private func load(_ place: Place) async -> UIImage? {
        let file = directory.appendingPathComponent("\(place.id).jpg")
        let noCoverage = directory.appendingPathComponent("\(place.id).none")

        let stored = await Task.detached(priority: .utility) { () -> UIImage? in
            guard let data = try? Data(contentsOf: file) else { return nil }
            return UIImage(data: data)?.preparingForDisplay()
        }.value
        if let stored { return stored }
        if FileManager.default.fileExists(atPath: noCoverage.path) { return nil }

        do {
            guard let scene = try await MKLookAroundSceneRequest(coordinate: place.coordinate).scene else {
                // Nessuna immagine Look Around qui: non si riprova a ogni apertura.
                FileManager.default.createFile(atPath: noCoverage.path, contents: nil)
                return nil
            }
            let options = MKLookAroundSnapshotter.Options()
            options.size = CGSize(width: 420, height: 520)
            options.traitCollection = UITraitCollection(displayScale: 2)
            options.pointOfInterestFilter = .excludingAll
            let snapshot = try await MKLookAroundSnapshotter(scene: scene, options: options).snapshot
            let image = snapshot.image
            if let data = image.jpegData(compressionQuality: 0.8) {
                try? data.write(to: file, options: .atomic)
            }
            return image
        } catch {
            // Rete assente o errore temporaneo: si riproverà la prossima volta.
            return nil
        }
    }
}
