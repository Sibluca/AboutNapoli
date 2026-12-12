import SwiftUI

/// La scena della Home (Discover): Napoli disegnata a tutto schermo con Pulcì che saluta, di giorno o di notte
/// secondo l'aspetto dell'iPhone. Il disegno (`home_scena`) è un'immagine sola; sopra, alla stessa scala, ci sono
/// la mano (`home_mano`) e i trattini gialli (`home_trattini`): solo loro si muovono. Ogni tanto la mano si spinge
/// verso di te come per invitarti; toccandola (è lei il pulsante): spinta più forte, raggi, vibrazione, e si apre
/// Scopri con uno zoom che parte dalla mano. Il fumetto sta dove lo mette il disegno, sopra il busto.
/// Gli strati si rifanno dai mockup con `Tools/home-scene.py`.
struct PulciHighFive: View {
    let message: String
    var onHighFive: () -> Void
    /// Dove sta il disegno sullo schermo (lo riempie, centrato: vedi `frame(filling:)`).
    let frame: CGRect

    /// Il disegno: 880 × 1786 punti, giorno e notte.
    static let canvas = CGSize(width: 880, height: 1786)

    /// Punti del disegno, in frazioni: il giorno e la notte hanno Pulcì e il fumetto poco spostati.
    struct Geometry {
        /// Il polso: da qui la mano cresce verso di te.
        let wrist: UnitPoint
        /// Il centro del palmo, dove si tocca.
        let palm: UnitPoint
        /// Il fumetto senza la punta.
        let bubble: CGRect

        static let day = Geometry(wrist: UnitPoint(x: 0.703, y: 0.515), palm: UnitPoint(x: 0.721, y: 0.432),
                                  bubble: CGRect(x: 0.4102, y: 0.5946, width: 0.5511, height: 0.0812))
        static let night = Geometry(wrist: UnitPoint(x: 0.705, y: 0.524), palm: UnitPoint(x: 0.715, y: 0.435),
                                    bubble: CGRect(x: 0.4159, y: 0.6075, width: 0.5432, height: 0.0773))
    }

    /// Diametro della zona da toccare intorno al palmo, rispetto alla larghezza del disegno.
    static let handTarget: CGFloat = 0.30

    /// Il riquadro del disegno che riempie `size` restando centrato, come `scaledToFill`.
    static func frame(filling size: CGSize) -> CGRect {
        let scale = max(size.width / canvas.width, size.height / canvas.height)
        let width = canvas.width * scale, height = canvas.height * scale
        return CGRect(x: (size.width - width) / 2, y: (size.height - height) / 2, width: width, height: height)
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.zoomNamespace) private var zoomNamespace
    @Environment(\.colorScheme) private var colorScheme
    @State private var hits = 0
    @State private var isWaiting = false

    private var geometry: Geometry { colorScheme == .dark ? .night : .day }

    private func point(_ unit: UnitPoint) -> CGPoint {
        CGPoint(x: frame.minX + frame.width * unit.x, y: frame.minY + frame.height * unit.y)
    }

    var body: some View {
        let palm = point(geometry.palm)
        let bubble = geometry.bubble
        ZStack(alignment: .topLeading) {
            layers

            HighFiveBurst(trigger: reduceMotion ? 0 : hits)
                .frame(width: frame.width * 0.42, height: frame.width * 0.42)
                .position(palm)

            // La mano è il pulsante: invisibile, ma grande abbastanza da prenderla al volo.
            Button(action: highFive) {
                Circle()
                    .fill(Color.clear)
                    .frame(width: frame.width * Self.handTarget, height: frame.width * Self.handTarget)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .disabled(isWaiting)
            .accessibilityLabel(String(localized: "Batti il 5 a Pulcì"))
            .accessibilityHint(String(localized: "Apre Scopri: scorri i posti a destra se ti piacciono, a sinistra per passare"))
            .zoomSource(.today, in: zoomNamespace)
            .position(palm)

            // Il fumetto copre esattamente quello del disegno; la punta va verso Pulcì.
            SpeechBubble(text: message, tail: .leading, fill: .white, tailPosition: 0.38,
                         fillsWidth: true, minHeight: frame.height * bubble.height,
                         font: .system(.body, design: .rounded, weight: .semibold))
                .environment(\.colorScheme, .light)
                .frame(width: frame.width * bubble.width + 12)
                .offset(x: frame.minX + frame.width * bubble.minX - 12, y: frame.minY + frame.height * bubble.minY)
                .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .sensoryFeedback(.impact(weight: .heavy, intensity: 1), trigger: hits)
    }

    // MARK: - Mano e trattini

    private var layers: some View {
        let wrist = geometry.wrist
        return ZStack {
            // Solo la mano si muove: invito ogni tanto, spinta quando la tocchi. Cresce sempre dal polso,
            // così copre la mano disegnata sotto e non si vedono bordi doppi.
            Image("home_mano")
                .resizable()
                .modifier(Beckon(isActive: !reduceMotion, scales: [1, 1.06, 1, 1.04, 1, 1], anchor: wrist))
                .modifier(Push(trigger: reduceMotion ? 0 : hits, peak: 1.16, anchor: wrist))

            // I trattini gialli si accendono con la mano e si allontanano quando spinge.
            Image("home_trattini")
                .resizable()
                .modifier(Beckon(isActive: !reduceMotion, scales: [1, 1.1, 1, 1.07, 1, 1], anchor: wrist, dims: true))
                .modifier(Push(trigger: reduceMotion ? 0 : hits, peak: 1.3, anchor: wrist))
        }
        .frame(width: frame.width, height: frame.height)
        .offset(x: frame.minX, y: frame.minY)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func highFive() {
        guard !isWaiting else { return }
        hits += 1
        isWaiting = true
        Task { @MainActor in
            // Lascia finire la spinta della mano prima di aprire Scopri.
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 150 : 550))
            isWaiting = false
            onHighFive()
        }
    }
}

// MARK: - Movimento

/// L'invito: ogni tanto la mano si spinge due volte verso di te, poi si ferma un momento.
/// Cresce dal polso, così copre sempre il disegno sotto. Con Riduci movimento resta ferma.
private struct Beckon: ViewModifier {
    let isActive: Bool
    /// Scala per ogni fase: due spinte, poi una pausa.
    let scales: [CGFloat]
    /// Il polso, da cui cresce la mano.
    let anchor: UnitPoint
    /// I trattini: più tenui a riposo, accesi sulle spinte.
    var dims = false

    func body(content: Content) -> some View {
        if isActive {
            content.phaseAnimator(scales.indices) { content, index in
                content
                    .scaleEffect(scales[index], anchor: anchor)
                    .opacity(dims ? (scales[index] > 1 ? 1 : 0.9) : 1)
            } animation: { index in
                // L'ultima fase ripete la quiete: è la pausa prima del prossimo invito.
                index == scales.count - 1 ? .linear(duration: 1.8) : .easeInOut(duration: 0.26)
            }
        } else {
            content
        }
    }
}

/// Il "batti il 5": la mano si spinge verso di te e torna.
private struct Push: ViewModifier {
    let trigger: Int
    let peak: CGFloat
    let anchor: UnitPoint

    private enum Phase: CaseIterable { case rest, push, settle }

    func body(content: Content) -> some View {
        content.phaseAnimator(Phase.allCases, trigger: trigger) { content, phase in
            content.scaleEffect(phase == .push ? peak : 1, anchor: anchor)
        } animation: { phase in
            // Al ritorno niente rimbalzo sotto 1: la mano coprirebbe meno di quella disegnata sotto.
            phase == .push ? .spring(response: 0.18, dampingFraction: 0.55) : .easeOut(duration: 0.32)
        }
    }
}

/// Raggi che partono dalla mano quando le batti il 5.
private struct HighFiveBurst: View {
    let trigger: Int

    private enum Phase: CaseIterable {
        case hidden, pop, fade

        var scale: CGFloat {
            switch self {
            case .hidden: 0.4
            case .pop: 1
            case .fade: 1.3
            }
        }

        var opacity: Double { self == .pop ? 1 : 0 }
    }

    var body: some View {
        GeometryReader { proxy in
            let radius = proxy.size.width * 0.42
            ZStack {
                ForEach(0..<10, id: \.self) { index in
                    Capsule()
                        .fill(index.isMultiple(of: 2) ? Theme.flame : Color(hex: 0xF5C657))
                        .frame(width: 5, height: proxy.size.width * 0.1)
                        .offset(y: -radius)
                        .rotationEffect(.degrees(Double(index) * 36))
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .phaseAnimator(Phase.allCases, trigger: trigger) { content, phase in
            content
                .scaleEffect(phase.scale)
                .opacity(phase.opacity)
        } animation: { phase in
            phase == .pop ? .spring(response: 0.2, dampingFraction: 0.6) : .easeOut(duration: 0.3)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Fumetto

/// Fumetto di Pulcì, con la punta verso di lui.
struct SpeechBubble: View {
    enum Tail { case trailing, leading, topLeading }

    let text: String
    var tail: Tail = .trailing
    /// Bianco sullo sfondo grigio della Home; grigio chiaro sui fogli bianchi.
    var fill: Color = Theme.raised
    /// Altezza della punta laterale, in frazione dell'altezza del fumetto.
    var tailPosition: CGFloat = 0.62
    /// Il fumetto occupa tutta la larghezza che gli si dà (non solo quella del testo).
    var fillsWidth = false
    /// Altezza minima del fumetto, punta esclusa.
    var minHeight: CGFloat = 0
    var font: Font = .pulciVoice

    var body: some View {
        Text(text)
            .font(font)
            .foregroundStyle(.primary)
            .fixedSize(horizontal: false, vertical: true)
            .contentTransition(.opacity)
            .frame(maxWidth: fillsWidth ? .infinity : nil, minHeight: max(minHeight - 28, 0), alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background {
                BubbleShape(tail: tail, tailPosition: tailPosition)
                    .fill(fill)
                    .shadow(color: .black.opacity(0.07), radius: 14, y: 6)
            }
            .padding(tailEdge, 12)
    }

    /// Spazio per la punta, dal lato in cui esce.
    private var tailEdge: Edge.Set {
        switch tail {
        case .trailing: .trailing
        case .leading: .leading
        case .topLeading: .top
        }
    }
}

/// Rettangolo arrotondato con la punta a destra, a sinistra o in alto a sinistra.
private struct BubbleShape: Shape {
    let tail: SpeechBubble.Tail
    var tailPosition: CGFloat = 0.62

    func path(in rect: CGRect) -> Path {
        var path = Path(roundedRect: rect, cornerRadius: 22, style: .continuous)
        switch tail {
        case .trailing:
            let tipY = rect.minY + rect.height * tailPosition
            path.move(to: CGPoint(x: rect.maxX - 2, y: tipY - 10))
            path.addQuadCurve(to: CGPoint(x: rect.maxX + 12, y: tipY + 6), control: CGPoint(x: rect.maxX + 4, y: tipY + 2))
            path.addQuadCurve(to: CGPoint(x: rect.maxX - 6, y: tipY + 10), control: CGPoint(x: rect.maxX + 2, y: tipY + 10))
        case .leading:
            let tipY = rect.minY + rect.height * tailPosition
            path.move(to: CGPoint(x: rect.minX + 2, y: tipY - 10))
            path.addQuadCurve(to: CGPoint(x: rect.minX - 12, y: tipY + 6), control: CGPoint(x: rect.minX - 4, y: tipY + 2))
            path.addQuadCurve(to: CGPoint(x: rect.minX + 6, y: tipY + 10), control: CGPoint(x: rect.minX - 2, y: tipY + 10))
        case .topLeading:
            let baseX = rect.minX + 30
            path.move(to: CGPoint(x: baseX, y: rect.minY + 2))
            path.addQuadCurve(to: CGPoint(x: baseX - 14, y: rect.minY - 14), control: CGPoint(x: baseX - 4, y: rect.minY - 4))
            path.addQuadCurve(to: CGPoint(x: baseX + 18, y: rect.minY + 2), control: CGPoint(x: baseX + 4, y: rect.minY - 2))
        }
        path.closeSubpath()
        return path
    }
}

#Preview {
    GeometryReader { proxy in
        PulciHighFive(message: String(localized: "Dammi il 5 e scopriamo posti nuovi!"), onHighFive: {},
                      frame: PulciHighFive.frame(filling: proxy.size))
    }
        .padding()
        .background(Theme.background)
}
