import SwiftUI

/// Chip del giorno: nero se selezionato, grigio altrimenti.
struct DayChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .lineLimit(1)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .frame(minHeight: 34)
                .foregroundStyle(isSelected ? Color(uiColor: .systemBackground) : Theme.ink)
                .background(isSelected ? Theme.ink : Theme.surface, in: Capsule())
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.15), value: isSelected)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    HStack {
        DayChip(title: "Oggi", isSelected: false) {}
        DayChip(title: "Domani", isSelected: true) {}
        DayChip(title: "Sab 5", isSelected: false) {}
    }
}
