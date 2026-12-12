import SwiftUI

/// Riquadro grigio con Pulcì che dà un suggerimento.
struct PulciTipView: View {
    let text: String
    var pose: PulciMascot.Pose = .tip
    var mascotSize: CGFloat = 34

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            PulciMascot(pose: pose)
                .frame(width: mascotSize, height: mascotSize)
            Text(text)
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

#Preview {
    PulciTipView(text: String(localized: "Scorri a destra se ti piace, a sinistra per passare. I posti che ti piacciono finiscono nel tuo profilo."))
        .padding()
}
