import SwiftUI
import UIKit

/// Mostra un'immagine degli asset; se non c'è ancora, usa un SF Symbol al suo posto.
struct AssetImage: View {
    let name: String
    let fallbackSymbol: String
    var fallbackColor: Color = .white

    var body: some View {
        if UIImage(named: name) != nil {
            Image(name)
                .resizable()
                .scaledToFit()
        } else {
            Image(systemName: fallbackSymbol)
                .resizable()
                .scaledToFit()
                .foregroundStyle(fallbackColor)
        }
    }
}
