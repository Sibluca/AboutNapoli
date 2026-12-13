import Foundation
import ImageIO
import UIKit
import UniformTypeIdentifiers
import CoreLocation

/// The memory photo files, only on the phone: Application Support/Ricordi.
/// Each photo is scaled down (long side 2800 px, HEIC) and gets a 600 px thumbnail.
/// The place where it was shot is not kept in the file: it is only used to suggest the place.
enum MemoryFiles {
    /// Maximum long side of a saved photo.
    static let maxPixel: CGFloat = 2800
    /// Long side of the thumbnail.
    static let thumbnailPixel: CGFloat = 600

    /// What is left after copying a photo into the app.
    struct Imported: Hashable {
        let fileName: String
        let width: Int
        let height: Int
        /// When it was shot, if the photo says so.
        let takenAt: Date?
        /// Where it was shot, if the photo says so. Not saved.
        let latitude: Double?
        let longitude: Double?

        var coordinate: CLLocationCoordinate2D? {
            guard let latitude, let longitude else { return nil }
            return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        }
    }

    /// Why a photo could not be copied.
    enum ImportError: Error {
        case unreadable
        case notSaved
    }

    // MARK: - Folders

    /// The memories folder. Its Italian name (and the thumbnails' one below) must stay:
    /// renaming them would lose the photos already saved on the phone.
    static var directory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appending(path: "Ricordi", directoryHint: .isDirectory)
    }

    /// The thumbnails folder, inside the memories folder.
    static var thumbnailsDirectory: URL {
        directory.appending(path: "Miniature", directoryHint: .isDirectory)
    }

    /// A photo's file in the memories folder.
    static func url(for fileName: String) -> URL {
        directory.appending(path: fileName)
    }

    /// The JPEG thumbnail of a photo.
    static func thumbnailURL(for fileName: String) -> URL {
        thumbnailsDirectory.appending(path: (fileName as NSString).deletingPathExtension + ".jpg")
    }

    // MARK: - Import and delete

    /// Copies a photo into the app's storage. Heavy work: call it off the main thread.
    static func importPhoto(_ data: Data) throws -> Imported {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetCount(source) > 0 else { throw ImportError.unreadable }

        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] ?? [:]
        guard let image = ImageDecoding.downsample(source, maxPixel: maxPixel) else { throw ImportError.unreadable }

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

        if let thumbnail = ImageDecoding.downsample(source, maxPixel: thumbnailPixel) {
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

    /// Takes a photo back from a copy of the memories: copies it into the app's folder with a new name
    /// and makes its thumbnail again. Heavy work: call it off the main thread.
    static func adopt(fileAt source: URL) throws -> String {
        try FileManager.default.createDirectory(at: thumbnailsDirectory, withIntermediateDirectories: true)
        let ext = source.pathExtension.isEmpty ? "jpg" : source.pathExtension.lowercased()
        let fileName = UUID().uuidString + "." + ext
        try FileManager.default.copyItem(at: source, to: url(for: fileName))
        if let image = CGImageSourceCreateWithURL(url(for: fileName) as CFURL, nil),
           let thumbnail = ImageDecoding.downsample(image, maxPixel: thumbnailPixel) {
            _ = write(thumbnail, to: thumbnailURL(for: fileName), type: .jpeg, quality: 0.8)
        }
        return fileName
    }

    /// Deletes a photo, its thumbnail and its cached images.
    static func delete(_ fileName: String) {
        try? FileManager.default.removeItem(at: url(for: fileName))
        try? FileManager.default.removeItem(at: thumbnailURL(for: fileName))
        MemoryImages.forget(fileName)
    }

    // MARK: - Helpers


    /// Writes `image` to `url`; on failure removes the half-written file and returns `false`.
    private static func write(_ image: CGImage, to url: URL, type: UTType, quality: Double) -> Bool {
        guard let destination = CGImageDestinationCreateWithURL(url as CFURL, type.identifier as CFString, 1, nil) else {
            return false
        }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        let done = CGImageDestinationFinalize(destination)
        if !done { try? FileManager.default.removeItem(at: url) }
        return done
    }

    /// When the photo was shot, from EXIF ("2026:12:05 15:42:10") or else from TIFF.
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

    /// Where the photo was shot, from its GPS data.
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

/// Loads thumbnails and photos from the app's storage, off the main thread, with a small cache.
enum MemoryImages {
    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 300
        return cache
    }()

    /// An image already in the cache.
    static func cached(_ fileName: String, thumbnail: Bool) -> UIImage? {
        cache.object(forKey: key(fileName, thumbnail: thumbnail))
    }

    /// A photo's thumbnail; when it is missing it is made from the photo.
    static func thumbnail(_ fileName: String) async -> UIImage? {
        if let image = cached(fileName, thumbnail: true) { return image }
        // On the photo queue, not on the Swift Concurrency pool: see `ImageDecoding`.
        let image = await ImageDecoding.run { () -> UIImage? in
            if let image = UIImage(contentsOfFile: MemoryFiles.thumbnailURL(for: fileName).path(percentEncoded: false)) {
                return image.preparingForDisplay() ?? image
            }
            // Thumbnail missing: make it from the photo.
            guard let source = CGImageSourceCreateWithURL(MemoryFiles.url(for: fileName) as CFURL, nil),
                  let cgImage = ImageDecoding.downsample(source, maxPixel: MemoryFiles.thumbnailPixel) else { return nil }
            return UIImage(cgImage: cgImage)
        }
        if let image { cache.setObject(image, forKey: key(fileName, thumbnail: true)) }
        return image
    }

    /// The full photo, scaled down to screen size.
    static func image(_ fileName: String, maxPixel: CGFloat = 2400) async -> UIImage? {
        if let image = cached(fileName, thumbnail: false) { return image }
        let image = await ImageDecoding.run { () -> UIImage? in
            guard let source = CGImageSourceCreateWithURL(MemoryFiles.url(for: fileName) as CFURL, nil),
                  let cgImage = ImageDecoding.downsample(source, maxPixel: maxPixel) else { return nil }
            return UIImage(cgImage: cgImage)
        }
        if let image { cache.setObject(image, forKey: key(fileName, thumbnail: false)) }
        return image
    }

    /// Drops a photo from the cache (after deleting it).
    static func forget(_ fileName: String) {
        cache.removeObject(forKey: key(fileName, thumbnail: true))
        cache.removeObject(forKey: key(fileName, thumbnail: false))
    }

    private static func key(_ fileName: String, thumbnail: Bool) -> NSString {
        (thumbnail ? "t-" + fileName : "f-" + fileName) as NSString
    }
}
