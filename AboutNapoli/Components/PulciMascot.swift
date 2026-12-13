import SwiftUI

/// The mascot Pulcì. Each pose is an image in Assets.xcassets;
/// when a pose is missing a system placeholder appears instead.
struct PulciMascot: View {
    /// One drawing for each moment of the app.
    enum Pose: String {
        case tip = "pulci_tip"              // avatar of the tips
        case celebrate = "pulci_celebrate"  // cheering with raised fists: end of the tour and postcard
        case search = "pulci_search"        // with the magnifying glass: the tour proposed after the high five
        case story = "pulci_story"          // with the scroll: tells the story of the place
        case reminder = "pulci_reminder"    // with the alarm clock: "Quando ci vai?"
        case napoli = "pulci_napoli"        // with the gulf behind: empty Ricordi
    }

    let pose: Pose

    var body: some View {
        AssetImage(name: pose.rawValue, fallbackSymbol: "theatermasks.fill", fallbackColor: .secondary)
            .accessibilityHidden(true)
    }
}

#Preview {
    HStack {
        PulciMascot(pose: .celebrate).frame(width: 160)
        PulciMascot(pose: .tip).frame(width: 40)
    }
    .padding()
    .background(Theme.background)
}
