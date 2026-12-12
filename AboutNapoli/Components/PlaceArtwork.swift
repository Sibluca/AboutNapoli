import SwiftUI

/// L'immagine di un luogo a tutto campo. In ordine: la foto negli asset (`photo_<id del posto>`),
/// la foto libera nel pacchetto (`photo_<id>.heic`, con il credito all'autore),
/// la vista Look Around di Apple Mappe, la grafica della categoria.
/// Occupa lo spazio che riceve: chi la usa decide misure e forma.
struct PlaceArtwork: View {
    let place: Place
    var iconSize: CGFloat = 96
    /// Mostra da dove viene l'immagine: l'autore della foto o "Look Around · Mappe".
    var showsAttribution = true
    /// Lato lungo in pixel a cui caricare la foto (le miniature ne chiedono meno).
    var maxPixel: CGFloat = 1200
    /// Dove mettere l'attribuzione, lontano dalle etichette di chi usa l'immagine.
    var attributionAlignment: Alignment = .topTrailing

    @State private var image: UIImage?
    @State private var isLookAround = false
    @State private var credit: PhotoCredit?

    private var attribution: String? {
        guard image != nil, showsAttribution else { return nil }
        if let credit { return "\(credit.kindLabel): \(credit.shortAuthor)" }
        return isLookAround ? String(localized: "Look Around · Mappe") : nil
    }

    var body: some View {
        CategoryArtwork(place: place, iconSize: iconSize)
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .transition(.opacity)
                }
            }
            .overlay(alignment: attributionAlignment) {
                if let attribution {
                    Text(attribution)
                        .lineLimit(1)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .frame(height: 22)
                        .glassSurface(in: Capsule())
                        .environment(\.colorScheme, .dark)
                        .dynamicTypeSize(...DynamicTypeSize.large)
                        .padding(12)
                }
            }
            .clipped()
            .task(id: place.id) {
                if let photo = UIImage(named: "photo_\(place.id)") {
                    image = photo
                    isLookAround = false
                    return
                }
                if PlacePhotos.hasPhoto(place.id) {
                    isLookAround = false
                    credit = PlacePhotos.credits[place.id]
                    image = PlacePhotos.cached(place.id, maxPixel: maxPixel)
                    guard image == nil else { return }
                    let loaded = await PlacePhotos.image(place.id, maxPixel: maxPixel)
                    withAnimation(.easeOut(duration: 0.25)) { image = loaded }
                    return
                }
                let loader = PlaceImageLoader.shared
                isLookAround = true
                image = loader.cachedImage(for: place)
                guard image == nil else { return }
                let loaded = await loader.image(for: place)
                withAnimation(.easeOut(duration: 0.35)) { image = loaded }
            }
            .accessibilityHidden(true)
    }
}

/// Grafica di categoria: sfumatura e icona del posto.
struct CategoryArtwork: View {
    let place: Place
    var iconSize: CGFloat = 96

    var body: some View {
        LinearGradient(colors: place.category.gradient, startPoint: .topLeading, endPoint: .bottomTrailing)
            .overlay {
                AssetImage(name: place.icon, fallbackSymbol: place.symbol)
                    .frame(width: iconSize, height: iconSize)
                    .shadow(color: .black.opacity(0.18), radius: 12, y: 8)
            }
    }
}

#Preview {
    if let place = PreviewData.store.places.first {
        PlaceArtwork(place: place)
            .frame(height: 340)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.window, style: .continuous))
            .padding()
    }
}
