import SwiftUI

/// The content of a toast ("Salvato nei tuoi posti · Vedi · Annulla", "Tolto dai salvati · Annulla").
struct ToastMessage: Equatable, Identifiable {
    let id = UUID()
    let icon: String
    var iconColor: Color = .white
    let text: String
    /// An extra button such as "Vedi"; whoever shows the toast decides what it does.
    var actionTitle: String? = nil
    /// "Annulla", as in Mail and Photos: the gesture just made is reverted.
    var undo: (@MainActor () -> Void)? = nil

    /// How long the toast stays on screen: longer when it has a button, longer still with VoiceOver.
    var duration: Duration {
        guard actionTitle != nil || undo != nil else { return .seconds(2.5) }
        return UIAccessibility.isVoiceOverRunning ? .seconds(10) : .seconds(5)
    }

    static func == (lhs: ToastMessage, rhs: ToastMessage) -> Bool { lhs.id == rhs.id }

    /// "Tolto dai salvati · Annulla" after removing a saved place (and its outing, if it had one).
    static func removedFromSaved(
        _ removed: CalendarActions.RemovedSaved,
        icon: String,
        undo: @escaping @MainActor () -> Void
    ) -> ToastMessage {
        ToastMessage(
            icon: icon,
            text: removed.scheduledDate == nil
                ? String(localized: "Tolto dai salvati")
                : String(localized: "Tolto dai salvati e dal calendario"),
            undo: undo
        )
    }
}

/// Shows one toast at a time and hides it when its time is up.
@MainActor
@Observable
final class ToastPresenter {
    private(set) var message: ToastMessage?
    @ObservationIgnored private var hideTask: Task<Void, Never>?

    /// Shows `message` in place of the current one. `duration` overrides the message's own.
    func show(_ message: ToastMessage, for duration: Duration? = nil) {
        hideTask?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { self.message = message }
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: duration ?? message.duration)
            guard !Task.isCancelled else { return }
            self?.hide()
        }
    }

    /// Hides the toast now.
    func hide() {
        hideTask?.cancel()
        guard message != nil else { return }
        withAnimation(.easeOut(duration: 0.25)) { message = nil }
    }
}

extension View {
    /// Floats the presenter's toast over this view, along the top or bottom edge.
    func toast(_ presenter: ToastPresenter, edge: VerticalEdge = .bottom) -> some View {
        overlay(alignment: edge == .top ? .top : .bottom) {
            if let message = presenter.message {
                ToastView(message: message)
                    .padding(edge == .top ? Edge.Set.top : .bottom, edge == .top ? 8 : 12)
                    .transition(.move(edge: edge == .top ? .top : .bottom).combined(with: .opacity))
            }
        }
    }
}

/// The dark toast pill.
struct ToastView: View {
    let message: ToastMessage
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: message.icon)
                .font(.caption.weight(.bold))
                .foregroundStyle(message.iconColor)
                .padding(.trailing, 4)
            Text(message.text)
                .font(.footnote.weight(.medium))
                .foregroundStyle(.white)
                .lineLimit(3)
                .multilineTextAlignment(.leading)
                .padding(.vertical, 8)
            if let title = message.actionTitle, let action {
                toastButton(title, action: action)
                    .padding(.leading, 4)
            }
            if let undo = message.undo {
                toastButton(String(localized: "Annulla"), action: undo)
                    .padding(.leading, message.actionTitle == nil ? 4 : 0)
            }
        }
        .padding(.leading, 18)
        .padding(.trailing, message.actionTitle == nil && message.undo == nil ? 18 : 10)
        .padding(.vertical, 2)
        .frame(minHeight: 44)
        .background(Theme.toast, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        // The pill grows with the text, but never enough to cover half the screen.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .padding(.horizontal, 20)
        .shadow(color: .black.opacity(0.2), radius: 10, y: 4)
    }

    /// A toast button: small text, but the whole height of the pill is tappable.
    private func toastButton(_ title: String, action: @escaping @MainActor () -> Void) -> some View {
        Button(title, action: action)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Theme.accent)
            // The message may wrap, the button never does.
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 8)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
    }
}

#Preview {
    VStack(spacing: 12) {
        ToastView(
            message: ToastMessage(icon: "heart.fill", iconColor: Theme.accent, text: String(localized: "Salvato nei tuoi posti"), actionTitle: String(localized: "Vedi"), undo: {}),
            action: {}
        )
        ToastView(message: ToastMessage(icon: "trash", text: String(localized: "Tolto dai salvati"), undo: {}))
        ToastView(message: ToastMessage(icon: "checkmark", text: String(localized: "Aggiunto al calendario · domani, 15:00")))
    }
}
