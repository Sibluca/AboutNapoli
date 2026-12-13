import SwiftUI

/// The Discover scene: Naples drawn full screen with Pulcì waving, by day or by night following
/// the iPhone's appearance. The drawing (`home_scena`) is a single image; on top of it, at the same scale, are
/// the hand (`home_mano`) and the yellow dashes (`home_trattini`): only they move. Every now and then the hand
/// pushes towards you as an invitation; tapping it (the hand is the button) gives a stronger push, rays and a
/// vibration, and Scopri opens zooming out of the hand. The speech bubble sits where the drawing puts it, above
/// the chest. The layers are rebuilt from the mockups with `Tools/home-scene.py`.
struct PulciHighFive: View {
    let message: String
    var onHighFive: () -> Void
    /// Where the drawing sits on screen (it fills it, centered: see `frame(filling:)`).
    let frame: CGRect

    /// The drawing: 880 × 1786 points, day and night.
    static let canvas = CGSize(width: 880, height: 1786)

    /// Points of the drawing, as fractions: day and night have Pulcì and the bubble slightly moved.
    struct Geometry {
        /// The wrist: the hand grows towards you from here.
        let wrist: UnitPoint
        /// The centre of the palm, where you tap.
        let palm: UnitPoint
        /// The speech bubble without its tail.
        let bubble: CGRect

        static let day = Geometry(wrist: UnitPoint(x: 0.703, y: 0.515), palm: UnitPoint(x: 0.721, y: 0.432),
                                  bubble: CGRect(x: 0.4102, y: 0.5946, width: 0.5511, height: 0.0812))
        static let night = Geometry(wrist: UnitPoint(x: 0.705, y: 0.524), palm: UnitPoint(x: 0.715, y: 0.435),
                                    bubble: CGRect(x: 0.4159, y: 0.6075, width: 0.5432, height: 0.0773))
    }

    /// Diameter of the tappable area around the palm, relative to the drawing's width.
    static let handTarget: CGFloat = 0.30

    /// The frame of the drawing that fills `size` and stays centered, like `scaledToFill`.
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

    /// A point of the drawing in screen coordinates.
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

            // The hand is the button: invisible, but large enough to catch on the fly.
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

            // The bubble covers exactly the drawn one; the tail points towards Pulcì.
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

    // MARK: - Hand and dashes

    private var layers: some View {
        let wrist = geometry.wrist
        return ZStack {
            // Only the hand moves: an invitation now and then, a push when you tap it. It always grows from the wrist,
            // so it covers the hand drawn below and no double edges show.
            Image("home_mano")
                .resizable()
                .modifier(Beckon(isActive: !reduceMotion, scales: [1, 1.06, 1, 1.04, 1, 1], anchor: wrist))
                .modifier(Push(trigger: reduceMotion ? 0 : hits, peak: 1.16, anchor: wrist))

            // The yellow dashes light up with the hand and move away when it pushes.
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

    /// The high five: push, rays and vibration, then Scopri opens.
    private func highFive() {
        guard !isWaiting else { return }
        hits += 1
        isWaiting = true
        Task { @MainActor in
            // Let the hand's push finish before opening Scopri.
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 150 : 550))
            isWaiting = false
            onHighFive()
        }
    }
}

// MARK: - Motion

/// The invitation: now and then the hand pushes towards you twice, then rests for a moment.
/// It grows from the wrist, so it always covers the drawing below. With Reduce Motion it stays still.
private struct Beckon: ViewModifier {
    let isActive: Bool
    /// Scale of each phase: two pushes, then a pause.
    let scales: [CGFloat]
    /// The wrist, from which the hand grows.
    let anchor: UnitPoint
    /// The dashes: fainter at rest, bright on the pushes.
    var dims = false

    func body(content: Content) -> some View {
        if isActive {
            content.phaseAnimator(scales.indices) { content, index in
                content
                    .scaleEffect(scales[index], anchor: anchor)
                    .opacity(dims ? (scales[index] > 1 ? 1 : 0.9) : 1)
            } animation: { index in
                // The last phase repeats the rest: it is the pause before the next invitation.
                index == scales.count - 1 ? .linear(duration: 1.8) : .easeInOut(duration: 0.26)
            }
        } else {
            content
        }
    }
}

/// The "high five": the hand pushes towards you and comes back.
private struct Push: ViewModifier {
    let trigger: Int
    let peak: CGFloat
    let anchor: UnitPoint

    /// Still, pushed out, back to rest.
    private enum Phase: CaseIterable { case rest, push, settle }

    func body(content: Content) -> some View {
        content.phaseAnimator(Phase.allCases, trigger: trigger) { content, phase in
            content.scaleEffect(phase == .push ? peak : 1, anchor: anchor)
        } animation: { phase in
            // No bounce below 1 on the way back: the hand would cover less than the one drawn below.
            phase == .push ? .spring(response: 0.18, dampingFraction: 0.55) : .easeOut(duration: 0.32)
        }
    }
}

/// Rays bursting from the hand when you give it a high five.
private struct HighFiveBurst: View {
    let trigger: Int

    /// Small and invisible, full size, larger and fading.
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

// MARK: - Speech bubble

/// Pulcì's speech bubble, with its tail pointing towards him.
struct SpeechBubble: View {
    /// The side the tail comes out of.
    enum Tail { case leading, topLeading }

    let text: String
    let tail: Tail
    /// White on the Discover sky; light lavender on white sheets.
    let fill: Color
    /// Height of the side tail, as a fraction of the bubble's height.
    var tailPosition: CGFloat = 0.62
    /// The bubble takes all the width it is given (not just the text's).
    var fillsWidth = false
    /// Minimum height of the bubble, tail excluded.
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

    /// Room for the tail, on the side it comes out of.
    private var tailEdge: Edge.Set {
        tail == .leading ? .leading : .top
    }
}

/// Rounded rectangle with the tail on the left or at the top left.
private struct BubbleShape: Shape {
    let tail: SpeechBubble.Tail
    var tailPosition: CGFloat = 0.62

    func path(in rect: CGRect) -> Path {
        var path = Path(roundedRect: rect, cornerRadius: 22, style: .continuous)
        switch tail {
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
