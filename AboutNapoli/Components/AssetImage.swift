import SwiftUI
import UIKit

/// An image from the asset catalog; while it is not there, an SF Symbol in its place.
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
