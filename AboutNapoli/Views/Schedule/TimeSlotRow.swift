import SwiftUI

/// Riga "◉ Pomeriggio      15:00" con bordo pervinca (la tinta) se selezionata.
struct TimeSlotRow: View {
    let slot: TimeSlot
    let isSelected: Bool
    var isDisabled: Bool = false
    let action: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // Con i caratteri per l'accessibilità l'ora va sotto il nome della fascia.
        let large = typeSize.isAccessibilitySize
        let text = large
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout(spacing: 10))
        Button(action: action) {
            HStack(spacing: 10) {
                Circle()
                    .strokeBorder(isSelected ? Theme.accent : Theme.border, lineWidth: isSelected ? 5 : 1.5)
                    .frame(width: 18, height: 18)

                text {
                    Text(slot.title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.ink)

                    if !large { Spacer() }

                    Text(slot.timeLabel)
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                }
                if large { Spacer(minLength: 0) }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(minHeight: 48)
            .contentShape(Rectangle())
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(isSelected ? Theme.accent : Theme.border, lineWidth: isSelected ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.4 : 1)
        .animation(.easeOut(duration: 0.15), value: isSelected)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    VStack(spacing: 8) {
        TimeSlotRow(slot: .mattina, isSelected: false, isDisabled: true) {}
        TimeSlotRow(slot: .pomeriggio, isSelected: true) {}
        TimeSlotRow(slot: .sera, isSelected: false) {}
    }
    .padding()
}
