import Foundation
import ImageIO

/// Decodes photos (HEIC) off the Swift Concurrency threads.
///
/// While it works, the HEVC decoder waits for other threads on a semaphore. When many decodes start
/// together on the cooperative pool (few threads, which do not grow) they fill it and block each other:
/// it happened with the thumbnails of a long tour, which stayed icons forever.
/// This queue uses its own threads, with at most three decodes at a time.
enum ImageDecoding {
    private static let queue: OperationQueue = {
        let queue = OperationQueue()
        queue.name = "ImageDecoding"
        queue.maxConcurrentOperationCount = 3
        queue.qualityOfService = .userInitiated
        return queue
    }()

    /// Runs `work` on the photo queue and returns its result.
    static func run<T: Sendable>(_ work: @escaping @Sendable () -> T) async -> T {
        await withCheckedContinuation { continuation in
            queue.addOperation { continuation.resume(returning: work()) }
        }
    }

    /// The first image of `source`, scaled so that its long side is at most `maxPixel` and rotated upright.
    static func downsample(_ source: CGImageSource, maxPixel: CGFloat) -> CGImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}
