import UIKit
import ImageIO

/// Who took a place's photo and under which license. The photos come from Wikimedia Commons
/// with a free license (public domain, CC0, CC BY, CC BY-SA): they must always be credited.
struct PhotoCredit: Codable, Hashable {
    /// The place's id.
    let id: String
    let author: String
    /// "CC BY-SA 4.0", "Pubblico dominio"…
    let license: String
    /// The file's page on Wikimedia Commons.
    let source: String
    /// True when the colors were adapted to the app's tones (CC licenses require saying so).
    let edited: Bool
    /// "painting" for the reproduction of a painting (the author is the painter); missing for a photo.
    var kind: String? = nil

    var isPainting: Bool { kind == "painting" }

    /// "Foto" or "Dipinto", for the label on the picture.
    var kindLabel: String { isPainting ? String(localized: "Dipinto") : String(localized: "Foto") }

    /// Short name for the label on the picture.
    var shortAuthor: String {
        let first = author.split(whereSeparator: { $0 == "\n" || $0 == "(" }).first.map(String.init) ?? author
        let trimmed = first.trimmingCharacters(in: .whitespaces)
        return trimmed.count > 26 ? String(trimmed.prefix(25)) + "…" : trimmed
    }

    /// "Foto di Mario Rossi · CC BY-SA 4.0 · colori adattati" ("Dipinto di Caravaggio · …" for paintings).
    var fullLine: String {
        var parts = [String(localized: "\(kindLabel) di \(author)"), license]
        if edited { parts.append(String(localized: "colori adattati")) }
        return parts.joined(separator: " · ")
    }
}

/// The pictures of the places. In order of preference: a photo in the asset catalog (`photo_<id>`),
/// a free photo in the app bundle (`photo_<id>.heic`, long side 1200 px, credits in `photo-credits.json`)
/// and a Look Around view from Apple Maps (`PlaceImageLoader`). Bundled photos load at the size
/// they are shown, with a small cache.
enum PlacePhotos {
    /// Where the picture of a place comes from.
    enum Source {
        case asset, bundled, lookAround
    }

    static let credits: [String: PhotoCredit] = {
        guard let url = Bundle.main.url(forResource: "photo-credits", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([PhotoCredit].self, from: data) else { return [:] }
        return Dictionary(list.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }()

    /// Where the picture of a place comes from.
    static func source(for placeID: String) -> Source {
        if UIImage(named: "photo_\(placeID)") != nil { return .asset }
        return hasPhoto(placeID) ? .bundled : .lookAround
    }

    /// Whether the bundle has a free photo of the place.
    static func hasPhoto(_ placeID: String) -> Bool { url(for: placeID) != nil }

    /// The picture already in memory, without waiting.
    @MainActor
    static func cachedImage(for place: Place, maxPixel: CGFloat) -> UIImage? {
        switch source(for: place.id) {
        case .asset: UIImage(named: "photo_\(place.id)")
        case .bundled: cache.object(forKey: key(place.id, maxPixel: maxPixel))
        case .lookAround: PlaceImageLoader.shared.cachedImage(for: place)
        }
    }

    /// The picture of a place, about `maxPixel` on the long side; `nil` when Look Around has no view there either.
    @MainActor
    static func image(for place: Place, maxPixel: CGFloat) async -> UIImage? {
        switch source(for: place.id) {
        case .asset: UIImage(named: "photo_\(place.id)")
        case .bundled: await bundledImage(place.id, maxPixel: maxPixel)
        case .lookAround: await PlaceImageLoader.shared.image(for: place)
        }
    }

    // MARK: - Bundled photos

    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 80
        return cache
    }()

    private static func url(for placeID: String) -> URL? {
        Bundle.main.url(forResource: "photo_\(placeID)", withExtension: "heic")
    }

    /// The long side rounded to a few values, so the cache is shared by similar screens.
    private static func bucket(_ pixels: CGFloat) -> Int {
        pixels <= 400 ? 400 : (pixels <= 900 ? 900 : 1200)
    }

    private static func key(_ placeID: String, maxPixel: CGFloat) -> NSString {
        "\(placeID)-\(bucket(maxPixel))" as NSString
    }

    /// A bundled photo at the size bucket of `maxPixel`, decoded on the photo queue and cached.
    private static func bundledImage(_ placeID: String, maxPixel: CGFloat) async -> UIImage? {
        let key = key(placeID, maxPixel: maxPixel)
        if let image = cache.object(forKey: key) { return image }
        guard let url = url(for: placeID) else { return nil }
        let size = CGFloat(bucket(maxPixel))
        // On the photo queue, not on the Swift Concurrency pool: see `ImageDecoding`.
        let image = await ImageDecoding.run { () -> UIImage? in
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                  let cgImage = ImageDecoding.downsample(source, maxPixel: size) else { return nil }
            return UIImage(cgImage: cgImage)
        }
        if let image { cache.setObject(image, forKey: key) }
        return image
    }
}
