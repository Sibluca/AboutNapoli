import SwiftUI

/// A window on a few places: each picture comes in from the right, stays a few seconds and leaves to the left, in a loop.
/// They are system horizontal pages: they can be swiped by hand and a vertical drag scrolls the page.
/// Each picture is a button: in Elenco it proposes a tour starting from that place.
/// No timer when Elenco is not visible, with VoiceOver or with Reduce Motion: it costs the phone little.
struct PlaceCarousel: View {
    let places: [Place]
    /// Height of the window.
    var height: CGFloat = 360
    /// Receives the tapped place.
    var onOpen: (Place) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.scenePhase) private var scenePhase

    /// The visible page (id of the slide).
    @State private var position: String?
    /// The page change in progress was decided by the carousel, not by the user.
    @State private var isAutomatic = false
    /// After a swipe by hand the carousel stops: the user is in charge.
    @State private var userTookControl = false

    /// How long each picture stays still.
    private let dwell: Duration = .seconds(3.2)
    private let slideDuration: Double = 0.6
    private static let loopSuffix = "#ciclo"

    /// A page of the carousel; the copy of the first place at the end has its own id.
    private struct Slide: Identifiable {
        let id: String
        let place: Place
        var isLoopCopy: Bool { id.hasSuffix(PlaceCarousel.loopSuffix) }
    }

    /// The places plus a copy of the first one at the end: reaching the copy jumps back to the first
    /// without animation, so the loop always moves to the left.
    private var slides: [Slide] {
        var result = places.map { Slide(id: $0.id, place: $0) }
        if places.count > 1, let first = places.first {
            result.append(Slide(id: first.id + Self.loopSuffix, place: first))
        }
        return result
    }

    /// Position of the visible page in `slides`.
    private var slideIndex: Int {
        guard let position else { return 0 }
        return slides.firstIndex { $0.id == position } ?? 0
    }

    /// Position of the visible page among the places, for the dots.
    private var pageIndex: Int {
        slideIndex % max(places.count, 1)
    }

    var body: some View {
        VStack(spacing: 12) {
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(slides) { slide in
                        Button {
                            onOpen(slide.place)
                        } label: {
                            CarouselSlide(place: slide.place)
                        }
                        .buttonStyle(PressableStyle())
                        .containerRelativeFrame(.horizontal)
                        .accessibilityLabel(String(localized: "I posti di oggi: \(slide.place.title), \(slide.place.zone.name)"))
                        .accessibilityHint(String(localized: "Ti propone un giro che parte da qui"))
                        .accessibilityHidden(slide.isLoopCopy)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $position)
            .scrollIndicators(.hidden)
            .frame(height: height)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.window, style: .continuous))
            .shadow(color: .black.opacity(0.12), radius: 18, y: 10)

            if places.count > 1 {
                PageDots(count: places.count, current: pageIndex)
            }
        }
        .task(id: AutoplayKey(count: places.count, isActive: scenePhase == .active)) {
            await autoplay()
        }
        .onChange(of: position) { _, newValue in
            if !isAutomatic { userTookControl = true }
            if let newValue, newValue.hasSuffix(Self.loopSuffix) {
                returnToFirst(from: newValue)
            }
        }
        .onChange(of: places.map(\.id)) { _, _ in
            position = nil
        }
    }

    // MARK: - Motion

    /// Moves to the next page every few seconds, until the user takes over.
    private func autoplay() async {
        guard places.count > 1, !voiceOver, !reduceMotion, scenePhase == .active else { return }
        while !Task.isCancelled {
            try? await Task.sleep(for: dwell)
            guard !Task.isCancelled, !userTookControl else { return }
            moveAutomatically(to: slides[min(slideIndex + 1, slides.count - 1)].id, animated: true)
        }
    }

    /// From the copy of the first place, jumps back to the real first one, invisibly.
    private func returnToFirst(from copyID: String) {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(slideDuration + 0.1))
            guard position == copyID, let first = places.first else { return }
            moveAutomatically(to: first.id, animated: false)
        }
    }

    /// Moves to a page on behalf of the carousel, so `onChange` does not mistake it for the user.
    private func moveAutomatically(to id: String, animated: Bool) {
        isAutomatic = true
        if animated {
            withAnimation(.smooth(duration: slideDuration)) { position = id }
        } else {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) { position = id }
        }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(slideDuration + 0.05))
            isAutomatic = false
        }
    }

    /// Restarts autoplay when the places change or the app comes back to the foreground.
    private struct AutoplayKey: Hashable {
        let count: Int
        let isActive: Bool
    }
}

/// A picture of the carousel: the place full size, name and zone at the bottom.
private struct CarouselSlide: View {
    let place: Place

    var body: some View {
        PlaceArtwork(place: place, iconSize: 110)
            .overlay {
                // Shades at the top and bottom: texts and labels stay readable on every photo.
                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(0.38), location: 0),
                        .init(color: .clear, location: 0.24),
                        .init(color: .clear, location: 0.5),
                        .init(color: .black.opacity(0.72), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .allowsHitTesting(false)
            }
            .overlay(alignment: .bottomLeading) {
                HStack(alignment: .bottom, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(place.title)
                            .font(.title2.bold())
                            .foregroundStyle(.white)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                        Label("\(place.category.name) · \(place.subtitle)", systemImage: place.category.symbol)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.white.opacity(0.88))
                            .lineLimit(2)
                    }
                    Spacer(minLength: 0)
                    // The tour that starts here: the route between two points.
                    Image(systemName: "point.bottomleft.forward.to.point.topright.scurvepath")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .glassSurface(in: Circle())
                }
                .padding(18)
                .environment(\.colorScheme, .dark)
            }
            .overlay(alignment: .topLeading) {
                if place.hiddenGem {
                    // The chip leaves room for the picture's attribution at the top right;
                    // when it does not fit, "Gemma nascosta" stays as an icon only.
                    ViewThatFits(in: .horizontal) {
                        HiddenGemChip()
                        HiddenGemChip(iconOnly: true)
                    }
                    .padding(.leading, 14)
                    .padding(.top, 14)
                    .padding(.trailing, 150)
                }
            }
    }
}

/// Dots under the carousel: the current one is longer.
private struct PageDots: View {
    let count: Int
    let current: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(index == current ? Color.primary : Color.secondary.opacity(0.35))
                    .frame(width: index == current ? 18 : 6, height: 6)
            }
        }
        .animation(.smooth(duration: 0.35), value: current)
        .accessibilityHidden(true)
    }
}

#Preview {
    PlaceCarousel(places: Array(PreviewData.store.places.prefix(3))) { _ in }
        .padding()
        .background(Theme.background)
}
