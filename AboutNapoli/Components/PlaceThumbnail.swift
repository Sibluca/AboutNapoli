import SwiftUI

/// Quadratino del posto nelle liste: la foto vera del posto; se il posto non ha una foto libera,
/// la stessa vista Look Around di Apple Mappe che compare in grande (`PlaceArtwork`).
/// Finché carica, o se non c'è nessuna immagine, resta l'icona della categoria su fondo colorato.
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
                if let asset = UIImage(named: "photo_\(place.id)") {
                    photo = asset
                    return
                }
                guard PlacePhotos.hasPhoto(place.id) else {
                    let loader = PlaceImageLoader.shared
                    if let cached = loader.cachedImage(for: place) {
                        photo = cached
                    } else {
                        photo = nil
                        if let loaded = await loader.image(for: place) {
                            withAnimation(.easeOut(duration: 0.2)) { photo = loaded }
                        }
                    }
                    return
                }
                if let cached = PlacePhotos.cached(place.id, maxPixel: 400) {
                    photo = cached
                } else if let loaded = await PlacePhotos.image(place.id, maxPixel: 400) {
                    withAnimation(.easeOut(duration: 0.2)) { photo = loaded }
                }
            }
            .accessibilityHidden(true)
    }
}
