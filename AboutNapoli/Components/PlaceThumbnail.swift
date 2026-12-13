import SwiftUI

/// A place's small square in lists, with the same picture as the large `PlaceArtwork`.
/// While it loads, or when there is no picture at all, the category icon on a colored background stays.
struct PlaceThumbnail: View {
    let place: Place
    var size: CGFloat = 40

    @State private var photo: UIImage?

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
            .fill(LinearGradient(colors: place.category.gradient, startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: size, height: size)
            .overlay {
                if let photo {
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFill()
                        .frame(width: size, height: size)
                        .transition(.opacity)
                } else {
                    AssetImage(name: place.icon, fallbackSymbol: place.symbol)
                        .padding(size * 0.2)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
            .task(id: place.id) {
                photo = PlacePhotos.cachedImage(for: place, maxPixel: 400)
                guard photo == nil, let loaded = await PlacePhotos.image(for: place, maxPixel: 400) else { return }
                withAnimation(.easeOut(duration: 0.2)) { photo = loaded }
            }
            .accessibilityHidden(true)
    }
}
