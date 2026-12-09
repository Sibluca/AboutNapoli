import SwiftUI

/// Pulcì che saluta con la mano alzata: la sua mano è il pulsante del "batti il 5".
/// Il corpo resta fermo; si muove solo la mano, che ogni tanto si spinge verso di te come per invitarti,
/// con i trattini gialli che si accendono. Toccandola: spinta più forte, raggi, vibrazione e si apre Scopri
/// (con uno zoom che parte dalla mano).
/// Il fumetto accanto gli dà la voce.
struct PulciHighFive: View {
    let message: String
    var onHighFive: () -> Void
    /// Larghezza del disegno di Pulcì, in punti (l'altezza segue le proporzioni).
    var size: CGFloat = 262

    /// Larghezza / altezza degli strati `pulci_home_*`.
    static let aspect: CGFloat = 900.0 / 997.0
    /// Il polso: da qui la mano cresce verso di te (frazioni del disegno).
    static let wrist = UnitPoint(x: 0.719, y: 0.644)
    /// Il centro del palmo, dove si tocca.
    static let palm = UnitPoint(x: 0.754, y: 0.456)
    /// Diametro della zona da toccare intorno al palmo, rispetto alla larghezza del disegno.
    static let handTarget: CGFloat = 0.44

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.zoomNamespace) private var zoomNamespace
    @State private var hits = 0
    @State private var isWaiting = false

    private var height: CGFloat { size / Self.aspect }

    private var palmPoint: CGPoint {
        CGPoint(x: size * Self.palm.x, y: height * Self.palm.y)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            pulci

            SpeechBubble(text: message, tail: .topLeading)
                .frame(width: size * 0.7, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.top, height * 0.76)
                .allowsHitTesting(false)
        }
        .sensoryFeedback(.impact(weight: .heavy, intensity: 1), trigger: hits)
    }

    // MARK: - Pulcì

    private var pulci: some View {
        ZStack {
            // Il disegno finisce a metà busto: in basso sfuma nello sfondo.
            Image("pulci_home_body")
                .resizable()
                .mask {
                    LinearGradient(stops: [.init(color: .black, location: 0.84), .init(color: .clear, location: 1)],
                                   startPoint: .top, endPoint: .bottom)
                }

            // Solo la mano si muove: invito ogni tanto, spinta quando la tocchi.
            Image("pulci_home_hand")
                .resizable()
                .modifier(Beckon(isActive: !reduceMotion, scales: [1, 1.06, 1, 1.04, 1, 1]))
                .modifier(Push(trigger: reduceMotion ? 0 : hits, peak: 1.16))

            // I trattini gialli si accendono con la mano e si allontanano quando spinge.
            Image("pulci_home_lines")
                .resizable()
                .modifier(Beckon(isActive: !reduceMotion, scales: [1, 1.1, 1, 1.07, 1, 1], dims: true))
                .modifier(Push(trigger: reduceMotion ? 0 : hits, peak: 1.3))
                .accessibilityHidden(true)
        }
        .frame(width: size, height: height)
        .accessibilityHidden(true)
        .overlay(alignment: .topLeading) {
            HighFiveBurst(trigger: reduceMotion ? 0 : hits)
                .frame(width: size * 0.7, height: size * 0.7)
                .position(palmPoint)
        }
        // La mano è il pulsante: invisibile, ma grande abbastanza da prenderla al volo.
        .overlay(alignment: .topLeading) {
            Button(action: highFive) {
                Circle()
                    .fill(Color.clear)
                    .frame(width: size * Self.handTarget, height: size * Self.handTarget)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .disabled(isWaiting)
            .position(palmPoint)
            .accessibilityLabel("Batti il 5 a Pulcì")
            .accessibilityHint("Apre Scopri: scorri i posti a destra se ti piacciono, a sinistra per passare")
            .zoomSource(.today, in: zoomNamespace)
        }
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
    /// I trattini: più tenui a riposo, accesi sulle spinte.
    var dims = false

    func body(content: Content) -> some View {
        if isActive {
            content.phaseAnimator(scales.indices) { content, index in
                content
                    .scaleEffect(scales[index], anchor: PulciHighFive.wrist)
                    .opacity(dims ? (scales[index] > 1 ? 1 : 0.6) : 1)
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

    private enum Phase: CaseIterable { case rest, push, settle }

    func body(content: Content) -> some View {
        content.phaseAnimator(Phase.allCases, trigger: trigger) { content, phase in
            content.scaleEffect(phase == .push ? peak : 1, anchor: PulciHighFive.wrist)
        } animation: { phase in
            phase == .push ? .spring(response: 0.18, dampingFraction: 0.55) : .spring(response: 0.4, dampingFraction: 0.7)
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

    var body: some View {
        Text(text)
            .font(.pulciVoice)
            .foregroundStyle(.primary)
            .fixedSize(horizontal: false, vertical: true)
            .contentTransition(.opacity)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background {
                BubbleShape(tail: tail)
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

    func path(in rect: CGRect) -> Path {
        var path = Path(roundedRect: rect, cornerRadius: 22, style: .continuous)
        switch tail {
        case .trailing:
            let tipY = rect.minY + rect.height * 0.62
            path.move(to: CGPoint(x: rect.maxX - 2, y: tipY - 10))
            path.addQuadCurve(to: CGPoint(x: rect.maxX + 12, y: tipY + 6), control: CGPoint(x: rect.maxX + 4, y: tipY + 2))
            path.addQuadCurve(to: CGPoint(x: rect.maxX - 6, y: tipY + 10), control: CGPoint(x: rect.maxX + 2, y: tipY + 10))
        case .leading:
            let tipY = rect.minY + rect.height * 0.62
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
    PulciHighFive(message: "Dammi il 5 se vuoi un itinerario!") {}
        .padding()
        .background(Theme.background)
}
