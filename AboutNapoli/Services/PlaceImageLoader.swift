import UIKit
import MapKit

/// Look Around pictures of the places without a photo: a view from Apple Maps near the place's coordinates.
/// The pictures stay in the phone's cache: the second time they arrive at once, even offline.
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

    /// The picture already in memory, without waiting.
    func cachedImage(for place: Place) -> UIImage? {
        memory.object(forKey: place.id as NSString)
    }

    /// The picture of the place, or `nil` when Look Around does not cover that spot.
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

    /// From the disk cache, otherwise a new Look Around snapshot (saved for next time).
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
                // No Look Around picture here: do not try again at every opening.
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
            // No network or a temporary error: it will try again next time.
            return nil
        }
    }
}
