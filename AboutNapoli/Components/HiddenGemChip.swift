import SwiftUI

/// L'etichetta "Gemma nascosta" sulle foto dei posti. Toccandola si apre una breve spiegazione,
/// così si capisce cosa vuol dire anche quando c'è solo la stellina.
struct HiddenGemChip: View {
    var iconOnly = false

    @State private var showsInfo = false

    static let explanation = String(localized: "Un posto che vale la visita ma che pochi turisti conoscono. Pulcì te li propone più spesso.")

    var body: some View {
        Button {
            showsInfo = true
        } label: {
            ImageChip(title: String(localized: "Gemma nascosta"), symbol: "sparkles", iconOnly: iconOnly)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(String(localized: "Gemma nascosta"))
        .accessibilityHint(Self.explanation)
        .popover(isPresented: $showsInfo) {
            VStack(alignment: .leading, spacing: 6) {
                Label(String(localized: "Gemma nascosta"), systemImage: "sparkles")
                    .font(.headline)
                    .foregroundStyle(Theme.accent)
                Text(Self.explanation)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(width: 280)
            .presentationCompactAdaptation(.popover)
        }
    }
}
