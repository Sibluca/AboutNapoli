import SwiftUI

/// A collection in the Achievements ("10 panorami", "Tutti i misteri"…): a circle with the symbol
/// that fills with the visits, and always the count "4/10", even when it is complete.
struct CollectionRow: View {
    let badge: Badge

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(badge.isUnlocked
                          ? AnyShapeStyle(LinearGradient(colors: [Color(hex: 0x9C9AFF), Theme.accent], startPoint: .topLeading, endPoint: .bottomTrailing))
                          : AnyShapeStyle(Theme.surface))
                if !badge.isUnlocked {
                    Circle()
                        .trim(from: 0, to: badge.fraction)
                        .stroke(Theme.accent, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
                Image(systemName: badge.symbol)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(badge.isUnlocked ? Color.white : Theme.secondaryText)
            }
            .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text(badge.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(badge.detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 4) {
                if badge.isUnlocked {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.bold))
                }
                Text("\(min(badge.progress, badge.goal))/\(badge.goal)")
                    .monospacedDigit()
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(badge.isUnlocked ? Theme.accent : Theme.secondaryText)
        }
        .padding(.vertical, 10)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(localized: "\(badge.title): \(min(badge.progress, badge.goal)) su \(badge.goal)\(badge.isUnlocked ? String(localized: ", completata") : "")"))
        .accessibilityHint(badge.detail)
    }
}

#Preview {
    VStack(spacing: 0) {
        CollectionRow(badge: Badge(id: "a", title: String(localized: "Prima scoperta"), detail: String(localized: "Visita il tuo primo posto"), symbol: "flag.fill", progress: 1, goal: 1))
        Divider()
        CollectionRow(badge: Badge(id: "b", title: String(localized: "10 panorami"), detail: String(localized: "Visita 10 panorami"), symbol: "binoculars.fill", progress: 4, goal: 10))
    }
    .padding()
}
