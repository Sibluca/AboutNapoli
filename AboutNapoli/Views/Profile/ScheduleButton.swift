import SwiftUI

/// The calendar button next to a saved place: opens "Quando ci vai?".
struct ScheduleButton: View {
    let placeTitle: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "calendar")
                .font(.subheadline.weight(.semibold))
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                .foregroundStyle(Theme.accent)
                .frame(width: 32, height: 32)
                .background(Theme.accentSoft, in: Circle())
                // The circle stays small, the tap area does not.
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(String(localized: "Scegli quando andare a \(placeTitle)"))
    }
}

#Preview {
    ScheduleButton(placeTitle: String(localized: "Cimitero delle Fontanelle")) {}
        .padding()
}
