import SwiftUI
import SwiftData

/// The photos of a memory full screen: swipe sideways for the others, pinch or double tap
/// to zoom, drag down to close. A tap hides or shows the controls.
struct MemoryViewer: View {
    let key: MemoryAlbumKey

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(PlaceStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: [SortDescriptor(\PhotoMemory.takenAt), SortDescriptor(\PhotoMemory.addedAt)]) private var all: [PhotoMemory]

    @State private var currentID: UUID
    @State private var showsChrome = true
    @State private var isZoomed = false
    @State private var dragOffset: CGFloat = 0
    @State private var editing: MemoryEditTarget?
    @State private var confirmsDelete = false

    init(key: MemoryAlbumKey, startID: UUID) {
        self.key = key
        _currentID = State(initialValue: startID)
    }

    /// The photos of this memory, in shot order.
    private var memories: [PhotoMemory] { all.filter(key.contains) }
    private var current: PhotoMemory? { memories.first { $0.id == currentID } }
    private var currentIndex: Int { memories.firstIndex { $0.id == currentID } ?? 0 }

    /// The more you drag down, the more of the album below shows.
    private var dragProgress: CGFloat { min(abs(dragOffset) / 300, 1) }

    var body: some View {
        ZStack {
            Color.black
                .opacity(1 - dragProgress * 0.7)
                .ignoresSafeArea()

            TabView(selection: $currentID) {
                ForEach(memories) { memory in
                    ZoomablePhoto(
                        memory: memory,
                        label: String(localized: "Foto di \(memory.subject.title(in: store)), \(DateFormatting.longDay(memory.takenAt))"),
                        isZoomed: $isZoomed
                    )
                    .tag(memory.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea()
            .offset(y: dragOffset)
            .scaleEffect(1 - dragProgress * 0.12)
            .simultaneousGesture(dismissDrag, including: isZoomed ? .none : .all)
            .onTapGesture {
                withAnimation(.easeOut(duration: 0.2)) { showsChrome.toggle() }
            }

            if showsChrome {
                chrome
                    // The controls over the photo grow with the text, but not enough to cover it.
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                    .opacity(1 - dragProgress)
                    .transition(.opacity)
            }
        }
        .environment(\.colorScheme, .dark)
        .statusBarHidden(!showsChrome)
        .sheet(item: $editing) { target in
            EditMemorySheet(memories: target.memories)
        }
        .confirmationDialog(String(localized: "Eliminare la foto?"), isPresented: $confirmsDelete, titleVisibility: .visible) {
            Button(String(localized: "Elimina foto"), role: .destructive) { deleteCurrent() }
        } message: {
            Text(String(localized: "Sparisce da About Napoli. Se è anche in Foto, lì resta."))
        }
        .onChange(of: memories.map(\.id)) { _, ids in
            // The photo was moved to another memory or deleted.
            guard !ids.contains(currentID) else { return }
            if let next = ids.first { currentID = next } else { dismiss() }
        }
    }

    // MARK: - Controls

    /// The top bar (close, place, day and position) and the bottom bar (share, edit, delete).
    private var chrome: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                circleButton("xmark", label: String(localized: "Chiudi")) { dismiss() }
                Spacer(minLength: 0)
                VStack(spacing: 2) {
                    Text(key.subject.title(in: store))
                        .font(.headline)
                        .lineLimit(1)
                    if let current {
                        Text(String(localized: "\(DateFormatting.longDay(current.takenAt)) · \(currentIndex + 1) di \(memories.count)"))
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.8))
                            .monospacedDigit()
                    }
                }
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                Spacer(minLength: 0)
                Color.clear.frame(width: 44, height: 44)
            }
            .padding(.horizontal, Theme.screenMargin)
            .padding(.bottom, 24)
            .background(alignment: .top) {
                LinearGradient(colors: [.black.opacity(0.55), .clear], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea(edges: .top)
            }

            Spacer()

            if let current {
                HStack {
                    ShareLink(item: MemoryFiles.url(for: current.fileName)) {
                        circleIcon("square.and.arrow.up")
                    }
                    .accessibilityLabel(String(localized: "Condividi"))
                    Spacer()
                    circleButton("pencil", label: String(localized: "Modifica posto e giorno")) {
                        editing = MemoryEditTarget(memories: [current])
                    }
                    Spacer()
                    circleButton("trash", label: String(localized: "Elimina")) { confirmsDelete = true }
                }
                .padding(.horizontal, 28)
                .padding(.top, 24)
                .background(alignment: .bottom) {
                    LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .top, endPoint: .bottom)
                        .ignoresSafeArea(edges: .bottom)
                }
            }
        }
    }

    /// A round glass button with a symbol.
    private func circleButton(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            circleIcon(symbol)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    /// The round glass background of the buttons.
    private func circleIcon(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.body.weight(.semibold))
            .foregroundStyle(.white)
            .frame(width: 44, height: 44)
            .glassSurface(in: Circle(), interactive: true)
            .contentShape(Circle())
    }

    // MARK: - Gestures and actions

    /// Drag down to close (not while zoomed in).
    private var dismissDrag: some Gesture {
        DragGesture(minimumDistance: 24)
            .onChanged { value in
                guard abs(value.translation.height) > abs(value.translation.width) else { return }
                dragOffset = value.translation.height
            }
            .onEnded { value in
                if abs(dragOffset) > 140 || abs(value.predictedEndTranslation.height) > 500 {
                    dismiss()
                } else {
                    withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .snappy) { dragOffset = 0 }
                }
            }
    }

    /// Deletes the photo on screen and moves to the next one (or closes when none is left).
    private func deleteCurrent() {
        guard let current else { return }
        let ids = memories.map(\.id)
        let index = ids.firstIndex(of: current.id) ?? 0
        let remaining = ids.filter { $0 != current.id }
        MemoryActions.delete([current], context: context)
        if remaining.isEmpty {
            dismiss()
        } else {
            currentID = remaining[min(index, remaining.count - 1)]
        }
    }
}

/// A photo that zooms with two fingers or a double tap, and pans while zoomed in.
private struct ZoomablePhoto: View {
    let memory: PhotoMemory
    let label: String
    @Binding var isZoomed: Bool

    @State private var image: UIImage?
    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    private let maxScale: CGFloat = 4

    var body: some View {
        GeometryReader { geometry in
            Group {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                } else {
                    // The thumbnail while the full photo arrives.
                    MemoryPhoto(fileName: memory.fileName)
                        .aspectRatio(CGFloat(max(memory.pixelWidth, 1)) / CGFloat(max(memory.pixelHeight, 1)), contentMode: .fit)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .scaleEffect(scale)
            .offset(offset)
            .gesture(
                MagnifyGesture()
                    .onChanged { value in
                        scale = min(max(lastScale * value.magnification, 1), maxScale)
                        isZoomed = scale > 1
                    }
                    .onEnded { _ in
                        lastScale = scale
                        if scale <= 1 { reset() }
                    }
            )
            .simultaneousGesture(
                DragGesture()
                    .onChanged { value in
                        offset = CGSize(
                            width: lastOffset.width + value.translation.width,
                            height: lastOffset.height + value.translation.height
                        )
                    }
                    .onEnded { _ in lastOffset = offset },
                including: scale > 1 ? .all : .none
            )
            .onTapGesture(count: 2) {
                withAnimation(.snappy) {
                    if scale > 1 {
                        reset()
                    } else {
                        scale = 2.5
                        lastScale = 2.5
                        isZoomed = true
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityAddTraits(.isImage)
        .task(id: memory.fileName) {
            image = await MemoryImages.image(memory.fileName)
        }
        .onDisappear {
            if scale > 1 { reset() }
        }
    }

    /// Back to normal size and position.
    private func reset() {
        scale = 1
        lastScale = 1
        offset = .zero
        lastOffset = .zero
        isZoomed = false
    }
}
