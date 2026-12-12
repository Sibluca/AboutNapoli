import SwiftUI

/// Dati di un toast ("Salvato nei tuoi posti · Vedi · Annulla", "Tolto dai salvati · Annulla").
struct ToastMessage: Equatable, Identifiable {
    let id = UUID()
    let icon: String
    var iconColor: Color = .white
    let text: String
    /// Un pulsante in più, per esempio "Vedi". Cosa fa lo decide chi mostra il toast.
    var actionTitle: String? = nil
    /// "Annulla", come in Mail e Foto: il gesto appena fatto torna indietro.
    var undo: (@MainActor () -> Void)? = nil

    /// Quanto resta sullo schermo: di più se c'è da toccare un pulsante, ancora di più con VoiceOver.
    var duration: Duration {
        guard actionTitle != nil || undo != nil else { return .seconds(2.5) }
        return UIAccessibility.isVoiceOverRunning ? .seconds(10) : .seconds(5)
    }

    static func == (lhs: ToastMessage, rhs: ToastMessage) -> Bool { lhs.id == rhs.id }
}

/// Pillola scura in basso.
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
        // La pillola cresce con il testo, ma non fino a coprire mezzo schermo.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .padding(.horizontal, 20)
        .shadow(color: .black.opacity(0.2), radius: 10, y: 4)
    }

    /// Pulsante del toast: scritta piccola, ma tutta l'altezza della pillola si può toccare.
    private func toastButton(_ title: String, action: @escaping @MainActor () -> Void) -> some View {
        Button(title, action: action)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Theme.accent)
            // Il testo del messaggio può andare a capo, il pulsante no.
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
