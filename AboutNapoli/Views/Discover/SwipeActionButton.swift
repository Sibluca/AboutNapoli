import SwiftUI

/// I pulsanti rotondi sotto la card: ✕ per passare, ♥ per salvare.
/// Crescono un poco mentre trascini la card verso di loro.
struct SwipeActionButton: View {
    enum Kind {
        case pass, like

        var symbol: String { self == .like ? "heart.fill" : "xmark" }
        var label: String { self == .like ? String(localized: "Mi piace") : String(localized: "Passo") }
        var size: CGFloat { self == .like ? 76 : 64 }
    }

    let kind: Kind
    /// Da 0 a 1: quanto la card è trascinata verso questo pulsante.
    var emphasis: CGFloat = 0
    let action: () -> Void

    @ScaledMetric(relativeTo: .title) private var scale: CGFloat = 1

    var body: some View {
        Button(action: action) {
            Image(systemName: kind.symbol)
                .font(.system(size: kind.size * 0.38, weight: .bold))
                .foregroundStyle(kind == .like ? Color.white : Color.primary)
                .frame(width: kind.size * min(scale, 1.3), height: kind.size * min(scale, 1.3))
                .background {
                    Circle()
                        .fill(kind == .like ? Theme.accent : Theme.raised)
                        .shadow(color: .black.opacity(kind == .like ? 0.18 : 0.10), radius: 12, y: 6)
                }
                .contentShape(Circle())
        }
        .buttonStyle(RoundPressStyle())
        .scaleEffect(1 + 0.12 * min(emphasis, 1))
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: emphasis)
        .accessibilityLabel(kind.label)
        .sensoryFeedback(.impact(weight: .light), trigger: emphasis >= 1)
    }
}

private struct RoundPressStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .opacity(isEnabled ? 1 : 0.4)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

#Preview {
    HStack(spacing: 32) {
        SwipeActionButton(kind: .pass) {}
        SwipeActionButton(kind: .like, emphasis: 0.5) {}
    }
    .padding()
    .background(Theme.background)
}
