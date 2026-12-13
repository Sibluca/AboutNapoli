import AVFoundation
import UIKit

/// The tour's quick shot, like BeReal: first the back camera, right after the front one,
/// merged into one photo with your face in a frame at the top left.
/// Without a front camera (or if it cannot start) only the photo of the place remains.
/// The Simulator has no camera: `isAvailable` is false and the shot is not offered.
final class QuickShotCamera: NSObject, @unchecked Sendable {
    let session = AVCaptureSession()
    private let output = AVCapturePhotoOutput()
    private let queue = DispatchQueue(label: "it.aboutnapoli.quickshot")
    private var input: AVCaptureDeviceInput?
    private var pending: ((Data?) -> Void)?

    /// Whether the device has a back camera.
    static var isAvailable: Bool {
        AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) != nil
    }

    /// Asks for permission (the first time) and turns the back camera on.
    func start() async -> Bool {
        let allowed: Bool
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: allowed = true
        case .notDetermined: allowed = await AVCaptureDevice.requestAccess(for: .video)
        default: allowed = false
        }
        guard allowed else { return false }
        return await withCheckedContinuation { continuation in
            queue.async {
                self.session.beginConfiguration()
                self.session.sessionPreset = .photo
                let ready = self.use(.back) && self.session.canAddOutput(self.output)
                if ready, !self.session.outputs.contains(self.output) { self.session.addOutput(self.output) }
                self.session.commitConfiguration()
                if ready { self.session.startRunning() }
                continuation.resume(returning: ready)
            }
        }
    }

    /// Turns the camera off.
    func stop() {
        queue.async { self.session.stopRunning() }
    }

    /// Back, then front, then the merged photo. `onFront` tells when it is the face's turn ("Ora sorridi!").
    func shoot(onFront: @escaping @MainActor () -> Void) async -> UIImage? {
        guard let backData = await capture(), let back = UIImage(data: backData) else { return nil }
        let switched = await switchCamera(to: .front)
        guard switched else { return back }
        await MainActor.run { onFront() }
        // A moment for the front camera to adjust light and focus.
        try? await Task.sleep(for: .milliseconds(450))
        let front = await capture().flatMap(UIImage.init(data:))
        _ = await switchCamera(to: .back)
        guard let front else { return back }
        return Self.compose(back: back, front: front)
    }

    // MARK: - Internals

    /// Must be called on the camera queue, inside begin/commitConfiguration.
    private func use(_ position: AVCaptureDevice.Position) -> Bool {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
              let newInput = try? AVCaptureDeviceInput(device: device) else { return false }
        if let input { session.removeInput(input) }
        guard session.canAddInput(newInput) else {
            if let input { session.addInput(input) }
            return false
        }
        session.addInput(newInput)
        input = newInput
        return true
    }

    /// Switches the session to the camera at `position`.
    private func switchCamera(to position: AVCaptureDevice.Position) async -> Bool {
        await withCheckedContinuation { continuation in
            queue.async {
                self.session.beginConfiguration()
                let done = self.use(position)
                self.session.commitConfiguration()
                continuation.resume(returning: done)
            }
        }
    }

    /// Takes one JPEG photo with the running session.
    private func capture() async -> Data? {
        await withCheckedContinuation { continuation in
            queue.async {
                guard self.session.isRunning else {
                    continuation.resume(returning: nil)
                    return
                }
                self.pending = { continuation.resume(returning: $0) }
                let settings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg])
                settings.flashMode = .off
                self.output.capturePhoto(with: settings, delegate: self)
            }
        }
    }

    /// The photo of the place full size, the face (mirrored, as you see it) in a frame with a white border.
    static func compose(back: UIImage, front: UIImage) -> UIImage {
        let size = back.size
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            back.draw(in: CGRect(origin: .zero, size: size))

            let width = size.width * 0.3
            let height = width * front.size.height / max(front.size.width, 1)
            let inset = size.width * 0.04
            let frame = CGRect(x: inset, y: inset, width: width, height: height)
            let radius = width * 0.12
            let path = UIBezierPath(roundedRect: frame, cornerRadius: radius)

            context.cgContext.saveGState()
            path.addClip()
            // Mirrored, as in the front camera preview.
            context.cgContext.translateBy(x: frame.midX, y: frame.midY)
            context.cgContext.scaleBy(x: -1, y: 1)
            front.draw(in: CGRect(x: -frame.width / 2, y: -frame.height / 2, width: frame.width, height: frame.height))
            context.cgContext.restoreGState()

            UIColor.white.setStroke()
            path.lineWidth = max(4, size.width * 0.008)
            path.stroke()
        }
    }
}

/// Hands the captured photo to the waiting `capture()`.
extension QuickShotCamera: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let data = error == nil ? photo.fileDataRepresentation() : nil
        queue.async {
            let done = self.pending
            self.pending = nil
            done?(data)
        }
    }
}
