import SwiftUI
import UIKit

/// La mascotte Pulcì. Ogni posa corrisponde a un'immagine in Assets.xcassets;
/// se una posa manca si usa il disegno base `pulci`.
struct PulciMascot: View {
    enum Pose: String {
        case highFive = "pulci_highfive"    // Home: chiede il 5
        case tip = "pulci_tip"              // avatar dei suggerimenti
        case celebrate = "pulci_celebrate"  // esulta a pugni alzati: card degli itinerari in Mappa → Elenco
        case search = "pulci_search"        // con la lente: l'itinerario che ti propone dopo il 5
        case story = "pulci_story"          // con la pergamena: racconta la storia del posto
        case reminder = "pulci_reminder"    // con la sveglia: "Quando ci vai?"
        case napoli = "pulci_napoli"        // col golfo alle spalle: Ricordi ancora vuoti
    }

    /// Disegno base, usato finché una posa non ha la sua immagine.
    static let baseImage = "pulci"

    let pose: Pose

    var body: some View {
        Group {
            if let name = imageName {
                Image(name)
                    .resizable()
                    .scaledToFit()
            } else {
                // Segnaposto se nel progetto non c'è nessuna immagine di Pulcì.
                Image(systemName: "theatermasks.fill")
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(.secondary)
                    .padding(8)
            }
        }
        .accessibilityHidden(true)
    }

    private var imageName: String? {
        if UIImage(named: pose.rawValue) != nil { return pose.rawValue }
        if UIImage(named: Self.baseImage) != nil { return Self.baseImage }
        return nil
    }
}

#Preview {
    HStack {
        PulciMascot(pose: .highFive).frame(width: 160)
        PulciMascot(pose: .tip).frame(width: 40)
    }
    .padding()
    .background(Theme.background)
}
