import SwiftUI

/// The segmented bar under "Scopri": one segment for each of the day's places.
/// The segments up to the current card are dark, the others grey.
struct DailyProgressBar: View {
    let total: Int
    let filled: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<max(total, 1), id: \.self) { index in
                Capsule()
                    .fill(index < filled ? Theme.ink : Theme.border)
                    .frame(height: 3)
            }
        }
        .animation(.easeOut(duration: 0.25), value: filled)
        .accessibilityElement()
        .accessibilityLabel(String(localized: "Posto \(min(filled, total)) di \(total) di oggi"))
    }
}

#Preview {
    VStack(spacing: 20) {
        DailyProgressBar(total: 3, filled: 1)
        DailyProgressBar(total: 3, filled: 2)
        DailyProgressBar(total: 3, filled: 3)
    }
    .padding()
}
