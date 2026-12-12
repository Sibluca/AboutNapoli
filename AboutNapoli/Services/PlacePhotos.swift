import UIKit
import ImageIO

/// Chi ha scattato la foto di un posto e con che licenza. Le foto vengono da Wikimedia Commons,
/// con licenza libera (pubblico dominio, CC0, CC BY, CC BY-SA): vanno sempre citate.
struct PhotoCredit: Codable, Hashable {
    /// Id del posto.
    let id: String
    let author: String
    /// "CC BY-SA 4.0", "Pubblico dominio"…
    let license: String
    let licenseUrl: String?
    /// Pagina del file su Wikimedia Commons.
    let source: String
    /// Vero se i colori sono stati adattati ai toni dell'app (va dichiarato per le licenze CC).
    let edited: Bool
    /// "dipinto" per la riproduzione di un quadro (l'autore è il pittore); se manca è una foto.
    var kind: String? = nil

    var isPainting: Bool { kind == "dipinto" }

    /// "Foto" o "Dipinto", per l'etichetta sull'immagine.
    var kindLabel: String { isPainting ? String(localized: "Dipinto") : String(localized: "Foto") }

    /// Nome breve per l'etichetta sull'immagine.
    var shortAuthor: String {
        let first = author.split(whereSeparator: { $0 == "\n" || $0 == "(" }).first.map(String.init) ?? author
        let trimmed = first.trimmingCharacters(in: .whitespaces)
        return trimmed.count > 26 ? String(trimmed.prefix(25)) + "…" : trimmed
    }

    /// "Foto di Mario Rossi · CC BY-SA 4.0 · colori adattati" ("Dipinto di Caravaggio · …" per i quadri)
    var fullLine: String {
        var parts = [String(localized: "\(kindLabel) di \(author)"), license]
        if edited { parts.append(String(localized: "colori adattati")) }
        return parts.joined(separator: " · ")
    }
}

/// Le foto dei posti nel pacchetto dell'app (`photo_<id>.heic`, lato lungo 1200 px) e i loro crediti
/// (`photo-credits.json`). Si caricano ridotte alla misura in cui si mostrano, con una piccola cache.
enum PlacePhotos {
    static let credits: [String: PhotoCredit] = {
        guard let url = Bundle.main.url(forResource: "photo-credits", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([PhotoCredit].self, from: data) else { return [:] }
        return Dictionary(list.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }()

    static func url(for placeID: String) -> URL? {
        Bundle.main.url(forResource: "photo_\(placeID)", withExtension: "heic")
    }

    static func hasPhoto(_ placeID: String) -> Bool { url(for: placeID) != nil }

    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 80
        return cache
    }()

    /// Lato lungo arrotondato a pochi valori, così la cache si riusa tra schermate simili.
    private static func bucket(_ pixels: CGFloat) -> Int {
        pixels <= 400 ? 400 : (pixels <= 900 ? 900 : 1200)
    }

    static func cached(_ placeID: String, maxPixel: CGFloat) -> UIImage? {
        cache.object(forKey: "\(placeID)-\(bucket(maxPixel))" as NSString)
    }

    static func image(_ placeID: String, maxPixel: CGFloat) async -> UIImage? {
        let size = bucket(maxPixel)
        let key = "\(placeID)-\(size)" as NSString
        if let image = cache.object(forKey: key) { return image }
        guard let url = url(for: placeID) else { return nil }
        // Sulla coda delle foto, non sul pool di Swift Concurrency: vedi `ImageDecoding`.
        let image = await ImageDecoding.run { () -> UIImage? in
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true,
                kCGImageSourceThumbnailMaxPixelSize: size
            ]
            guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
            return UIImage(cgImage: cgImage)
        }
        if let image { cache.setObject(image, forKey: key) }
        return image
    }
}
