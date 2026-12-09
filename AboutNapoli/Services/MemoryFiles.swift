import Foundation
import ImageIO
import UIKit
import UniformTypeIdentifiers
import CoreLocation

/// I file delle foto ricordo, solo sul telefono: Application Support/Ricordi.
/// Ogni foto viene ridotta (lato lungo 2800 px, HEIC) e ha una miniatura da 600 px.
/// La posizione dello scatto non viene salvata nel file: serve solo a suggerire il posto.
enum MemoryFiles {
    /// Lato lungo massimo della foto salvata.
    static let maxPixel: CGFloat = 2800
    /// Lato lungo della miniatura.
    static let thumbnailPixel: CGFloat = 600

    /// Quello che resta dopo aver copiato una foto nell'app.
    struct Imported: Hashable {
        let fileName: String
        let width: Int
        let height: Int
        /// Data dello scatto, se la foto ce l'ha.
        let takenAt: Date?
        /// Dove è stata scattata, se la foto lo dice. Non viene salvato.
        let latitude: Double?
        let longitude: Double?

        var coordinate: CLLocationCoordinate2D? {
            guard let latitude, let longitude else { return nil }
            return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        }
    }

    enum ImportError: Error {
        case unreadable
        case notSaved
    }

    // MARK: - Cartelle

    static var directory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appending(path: "Ricordi", directoryHint: .isDirectory)
    }

    static var thumbnailsDirectory: URL {
        directory.appending(path: "Miniature", directoryHint: .isDirectory)
    }

    static func url(for fileName: String) -> URL {
        directory.appending(path: fileName)
    }

    static func thumbnailURL(for fileName: String) -> URL {
        thumbnailsDirectory.appending(path: (fileName as NSString).deletingPathExtension + ".jpg")
    }

    // MARK: - Importare ed eliminare

    /// Copia una foto nella memoria dell'app. Lavoro pesante: chiamala fuori dal thread principale.
    static func importPhoto(_ data: Data) throws -> Imported {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetCount(source) > 0 else { throw ImportError.unreadable }

        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] ?? [:]
        guard let image = downsample(source, maxPixel: maxPixel) else { throw ImportError.unreadable }

        try FileManager.default.createDirectory(at: thumbnailsDirectory, withIntermediateDirectories: true)
        let name = UUID().uuidString
        let fileName: String
        if write(image, to: directory.appending(path: name + ".heic"), type: .heic, quality: 0.8) {
            fileName = name + ".heic"
        } else if write(image, to: directory.appending(path: name + ".jpg"), type: .jpeg, quality: 0.85) {
            fileName = name + ".jpg"
        } else {
            throw ImportError.notSaved
        }

        if let thumbnail = downsample(source, maxPixel: thumbnailPixel) {
            _ = write(thumbnail, to: thumbnailURL(for: fileName), type: .jpeg, quality: 0.8)
        }

        let coordinate = gpsCoordinate(properties)
        return Imported(
            fileName: fileName,
            width: image.width,
            height: image.height,
            takenAt: captureDate(properties),
            latitude: coordinate?.latitude,
            longitude: coordinate?.longitude
        )
    }

    /// Riprende una foto da una copia dei Ricordi: la copia nella cartella dell'app con un nome nuovo
    /// e rifà la miniatura. Lavoro pesante: chiamala fuori dal thread principale.
    static func adopt(fileAt source: URL) throws -> String {
        try FileManager.default.createDirectory(at: thumbnailsDirectory, withIntermediateDirectories: true)
        let ext = source.pathExtension.isEmpty ? "jpg" : source.pathExtension.lowercased()
        let fileName = UUID().uuidString + "." + ext
        try FileManager.default.copyItem(at: source, to: url(for: fileName))
        if let image = CGImageSourceCreateWithURL(url(for: fileName) as CFURL, nil),
           let thumbnail = downsample(image, maxPixel: thumbnailPixel) {
            _ = write(thumbnail, to: thumbnailURL(for: fileName), type: .jpeg, quality: 0.8)
        }
        return fileName
    }

    static func delete(_ fileName: String) {
        try? FileManager.default.removeItem(at: url(for: fileName))
        try? FileManager.default.removeItem(at: thumbnailURL(for: fileName))
        MemoryImages.forget(fileName)
    }

    // MARK: - Aiuti

    static func downsample(_ source: CGImageSource, maxPixel: CGFloat) -> CGImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    private static func write(_ image: CGImage, to url: URL, type: UTType, quality: Double) -> Bool {
        guard let destination = CGImageDestinationCreateWithURL(url as CFURL, type.identifier as CFString, 1, nil) else {
            return false
        }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        let done = CGImageDestinationFinalize(destination)
        if !done { try? FileManager.default.removeItem(at: url) }
        return done
    }

    /// Data dello scatto dall'EXIF ("2026:12:05 15:42:10"), o in mancanza dal TIFF.
    private static func captureDate(_ properties: [CFString: Any]) -> Date? {
        let exif = properties[kCGImagePropertyExifDictionary] as? [CFString: Any]
        let tiff = properties[kCGImagePropertyTIFFDictionary] as? [CFString: Any]
        let raw = (exif?[kCGImagePropertyExifDateTimeOriginal] as? String)
            ?? (exif?[kCGImagePropertyExifDateTimeDigitized] as? String)
            ?? (tiff?[kCGImagePropertyTIFFDateTime] as? String)
        guard let raw else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy:MM:dd HH:mm:ss"
        return formatter.date(from: raw)
    }

    private static func gpsCoordinate(_ properties: [CFString: Any]) -> CLLocationCoordinate2D? {
        guard let gps = properties[kCGImagePropertyGPSDictionary] as? [CFString: Any],
              var latitude = gps[kCGImagePropertyGPSLatitude] as? Double,
              var longitude = gps[kCGImagePropertyGPSLongitude] as? Double else { return nil }
        if (gps[kCGImagePropertyGPSLatitudeRef] as? String) == "S" { latitude = -latitude }
        if (gps[kCGImagePropertyGPSLongitudeRef] as? String) == "W" { longitude = -longitude }
        let coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        return CLLocationCoordinate2DIsValid(coordinate) ? coordinate : nil
    }
}

/// Carica miniature e foto dalla memoria dell'app, fuori dal thread principale, con una piccola cache.
enum MemoryImages {
    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 300
        return cache
    }()

    static func cached(_ fileName: String, thumbnail: Bool) -> UIImage? {
        cache.object(forKey: key(fileName, thumbnail: thumbnail))
    }

    static func thumbnail(_ fileName: String) async -> UIImage? {
        if let image = cached(fileName, thumbnail: true) { return image }
        // Sulla coda delle foto, non sul pool di Swift Concurrency: vedi `ImageDecoding`.
        let image = await ImageDecoding.run { () -> UIImage? in
            if let image = UIImage(contentsOfFile: MemoryFiles.thumbnailURL(for: fileName).path(percentEncoded: false)) {
                return image.preparingForDisplay() ?? image
            }
            // Miniatura mancante: la ricava dalla foto.
            guard let source = CGImageSourceCreateWithURL(MemoryFiles.url(for: fileName) as CFURL, nil),
                  let cgImage = MemoryFiles.downsample(source, maxPixel: MemoryFiles.thumbnailPixel) else { return nil }
            return UIImage(cgImage: cgImage)
        }
        if let image { cache.setObject(image, forKey: key(fileName, thumbnail: true)) }
        return image
    }

    /// La foto intera, ridotta alla misura dello schermo.
    static func image(_ fileName: String, maxPixel: CGFloat = 2400) async -> UIImage? {
        if let image = cached(fileName, thumbnail: false) { return image }
        let image = await ImageDecoding.run { () -> UIImage? in
            guard let source = CGImageSourceCreateWithURL(MemoryFiles.url(for: fileName) as CFURL, nil),
                  let cgImage = MemoryFiles.downsample(source, maxPixel: maxPixel) else { return nil }
            return UIImage(cgImage: cgImage)
        }
        if let image { cache.setObject(image, forKey: key(fileName, thumbnail: false)) }
        return image
    }

    static func forget(_ fileName: String) {
        cache.removeObject(forKey: key(fileName, thumbnail: true))
        cache.removeObject(forKey: key(fileName, thumbnail: false))
    }

    private static func key(_ fileName: String, thumbnail: Bool) -> NSString {
        (thumbnail ? "t-" + fileName : "f-" + fileName) as NSString
    }
}
