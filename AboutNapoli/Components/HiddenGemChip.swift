import SwiftUI

/// The "Gemma nascosta" label on place pictures. Tapping it opens a short explanation,
/// so the meaning is clear even when only the sparkles icon is shown.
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
