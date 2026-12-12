import SwiftUI

/// La finestra sui posti di oggi: ogni immagine entra da destra, resta qualche secondo ed esce a sinistra, in ciclo.
/// Sono pagine orizzontali di sistema: si scorrono a mano e il trascinamento verticale fa scorrere la pagina.
/// Ogni immagine è un pulsante: nell'Elenco della Mappa propone un giro che parte da quel posto.
/// Niente timer quando l'Elenco non è visibile, con VoiceOver o con Riduci movimento: costa poco al telefono.
struct PlaceCarousel: View {
    let places: [Place]
    /// Altezza della finestra.
    var height: CGFloat = 360
    /// Riceve il posto toccato.
    var onOpen: (Place) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.scenePhase) private var scenePhase

    /// Pagina visibile (id della slide).
    @State private var position: String?
    /// Il cambio di pagina in corso l'ha deciso il carosello, non chi lo usa.
    @State private var isAutomatic = false
    /// Dopo uno scorrimento a mano il carosello si ferma: comanda chi lo usa.
    @State private var userTookControl = false

    /// Quanto resta ferma ogni immagine.
    private let dwell: Duration = .seconds(3.2)
    private let slideDuration: Double = 0.6
    private static let loopSuffix = "#ciclo"

    private struct Slide: Identifiable {
        let id: String
        let place: Place
        var isLoopCopy: Bool { id.hasSuffix(PlaceCarousel.loopSuffix) }
    }

    /// I posti più una copia del primo in fondo: arrivati alla copia si torna al primo senza animazione,
    /// così il ciclo va sempre verso sinistra.
    private var slides: [Slide] {
        var result = places.map { Slide(id: $0.id, place: $0) }
        if places.count > 1, let first = places.first {
            result.append(Slide(id: first.id + Self.loopSuffix, place: first))
        }
        return result
    }

    private var slideIndex: Int {
        guard let position else { return 0 }
        return slides.firstIndex { $0.id == position } ?? 0
    }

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

    // MARK: - Movimento

    private func autoplay() async {
        guard places.count > 1, !voiceOver, !reduceMotion, scenePhase == .active else { return }
        while !Task.isCancelled {
            try? await Task.sleep(for: dwell)
            guard !Task.isCancelled, !userTookControl else { return }
            moveAutomatically(to: slides[min(slideIndex + 1, slides.count - 1)].id, animated: true)
        }
    }

    /// Dalla copia del primo posto torna al vero primo, senza che si veda.
    private func returnToFirst(from copyID: String) {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(slideDuration + 0.1))
            guard position == copyID, let first = places.first else { return }
            moveAutomatically(to: first.id, animated: false)
        }
    }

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

    private struct AutoplayKey: Hashable {
        let count: Int
        let isActive: Bool
    }
}

/// Un'immagine del carosello: luogo a tutto campo, nome e zona sul fondo.
private struct CarouselSlide: View {
    let place: Place

    var body: some View {
        PlaceArtwork(place: place, iconSize: 110)
            .overlay {
                // Velature in alto e in basso: testi ed etichette restano leggibili su ogni foto.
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
                    // Il giro che parte da qui: il percorso tra due punti.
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
                // Le etichette lasciano spazio all'attribuzione di Mappe in alto a destra;
                // se non ci stanno, "Gemma nascosta" resta solo come icona.
                ViewThatFits(in: .horizontal) {
                    chips(compactGem: false)
                    chips(compactGem: true)
                }
                .padding(.leading, 14)
                .padding(.top, 14)
                .padding(.trailing, 150)
            }
    }

    private func chips(compactGem: Bool) -> some View {
        HStack(spacing: 8) {
            if place.hiddenGem {
                HiddenGemChip(iconOnly: compactGem)
            }
        }
    }
}

/// Puntini sotto il carosello: quello attuale è più lungo.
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
