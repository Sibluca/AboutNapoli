import SwiftUI

/// Pallino numerato per le tappe degli itinerari.
struct NumberPin: View {
    let number: Int
    var size: CGFloat = 28

    var body: some View {
        Text("\(number)")
            .font(.system(size: size * 0.5, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Theme.accent, in: Circle())
            .overlay(Circle().strokeBorder(.white, lineWidth: 2))
            .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
    }
}

#Preview {
    HStack {
        NumberPin(number: 1)
        NumberPin(number: 2)
    }
}
