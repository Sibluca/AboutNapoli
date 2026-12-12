import SwiftUI

/// Riquadro con un numero e un'etichetta ("3 Salvati").
struct StatPill: View {
    let value: Int
    let label: String
    let symbol: String

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.accent)
            Text("\(value)")
                .font(.title3.bold())
                .foregroundStyle(.primary)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    HStack {
        StatPill(value: 4, label: String(localized: "Salvati"), symbol: "heart.fill")
        StatPill(value: 2, label: String(localized: "Visitati"), symbol: "checkmark.seal.fill")
        StatPill(value: 1, label: String(localized: "Badge"), symbol: "rosette")
    }
    .padding()
}
