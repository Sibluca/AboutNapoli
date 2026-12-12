import SwiftUI
import AVFoundation
import SwiftData

/// "Scatta al volo" durante il giro: un tocco, la foto del posto e subito dopo la tua faccia, unite come in BeReal.
/// La foto finisce nei Ricordi, sul posto della tappa.
struct QuickShotView: View {
    let place: Place
    var onSaved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var camera = QuickShotCamera()
    @State private var step: Step = .starting

    private enum Step {
        case starting, ready, back, front, saving
        case review(UIImage)
        case unavailable
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            switch step {
            case .review(let image):
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .padding(.horizontal, 12)
                    .accessibilityLabel(String(localized: "La foto appena scattata a \(place.title)"))
            case .unavailable:
                ContentUnavailableView(
                    String(localized: "Fotocamera non disponibile"),
                    systemImage: "camera.fill",
                    description: Text(String(localized: "Permetti ad About Napoli di usare la fotocamera in Impostazioni, oppure aggiungi le foto dai Ricordi."))
                )
                .foregroundStyle(.white)
            default:
                CameraPreview(session: camera.session)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .padding(.horizontal, 12)
                    .overlay {
                        if case .front = step {
                            Text(String(localized: "Ora sorridi!"))
                                .font(.title.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 22)
                                .padding(.vertical, 12)
                                .background(.black.opacity(0.45), in: Capsule())
                                .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .accessibilityHidden(true)
            }
        }
        .safeAreaInset(edge: .top) { topBar }
        .safeAreaInset(edge: .bottom) { bottomBar }
        .environment(\.colorScheme, .dark)
        .task {
            guard QuickShotCamera.isAvailable, await camera.start() else {
                step = .unavailable
                return
            }
            step = .ready
        }
        .onDisappear { camera.stop() }
    }

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.headline)
                    .frame(width: 44, height: 44)
                    .glassSurface(in: Circle(), interactive: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "Chiudi"))
            Spacer()
            VStack(spacing: 2) {
                Text(String(localized: "Al volo"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(place.title)
                    .font(.headline)
                    .lineLimit(1)
            }
            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    @ViewBuilder
    private var bottomBar: some View {
        Group {
            switch step {
            case .review(let image):
                HStack(spacing: 12) {
                    Button(String(localized: "Rifai")) { step = .ready }
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                        .controlSize(.large)
                        .tint(.white)
                    Button {
                        save(image)
                    } label: {
                        Label(String(localized: "Salva nei Ricordi"), systemImage: "checkmark")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .prominentActionStyle()
                    .controlSize(.large)
                }
            case .unavailable:
                Button(String(localized: "Chiudi")) { dismiss() }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .controlSize(.large)
                    .tint(.white)
            default:
                shutter
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 8)
    }

    private var shutter: some View {
        Button(action: shoot) {
            ZStack {
                Circle().strokeBorder(.white, lineWidth: 5)
                Circle().fill(.white).padding(9)
                if case .starting = step {
                    ProgressView().tint(.black)
                }
            }
            .frame(width: 78, height: 78)
        }
        .buttonStyle(.plain)
        .disabled(!isReady)
        .opacity(isReady ? 1 : 0.6)
        .sensoryFeedback(.impact, trigger: isShooting)
        .accessibilityLabel(String(localized: "Scatta"))
        .accessibilityHint(String(localized: "Scatta il posto e subito dopo te, con la fotocamera davanti"))
    }

    private var isReady: Bool {
        if case .ready = step { return true }
        return false
    }

    private var isShooting: Bool {
        switch step {
        case .back, .front: true
        default: false
        }
    }

    private func shoot() {
        step = .back
        Task {
            let image = await camera.shoot {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { step = .front }
            }
            step = image.map { .review($0) } ?? .ready
        }
    }

    private func save(_ image: UIImage) {
        step = .saving
        Task {
            let imported = await Task.detached(priority: .userInitiated) { () -> MemoryFiles.Imported? in
                guard let data = image.jpegData(compressionQuality: 0.9) else { return nil }
                return try? MemoryFiles.importPhoto(data)
            }.value
            if let imported {
                MemoryActions.add([imported], subject: .place(place.id), day: nil, context: context)
                onSaved()
                dismiss()
            } else {
                step = .review(image)
            }
        }
    }
}

/// Quello che vede la fotocamera, a tutto riquadro.
private struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.backgroundColor = .black
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}
}
