import SwiftUI

/// A place's picture filling the space it is given (see `PlacePhotos` for where it comes from),
/// over the category artwork while it loads or when there is none. The caller decides size and shape.
struct PlaceArtwork: View {
    let place: Place
    var iconSize: CGFloat = 96
    /// Shows where the picture comes from: the photo's author or "Look Around · Mappe".
    var showsAttribution = true
    /// Long side in pixels at which to load the photo (thumbnails ask for less).
    var maxPixel: CGFloat = 1200
    /// Where to put the attribution, away from the caller's own labels.
    var attributionAlignment: Alignment = .topTrailing

    @State private var image: UIImage?
    @State private var source: PlacePhotos.Source?

    private var attribution: String? {
        guard image != nil, showsAttribution else { return nil }
        switch source {
        case .bundled: return PlacePhotos.credits[place.id].map { "\($0.kindLabel): \($0.shortAuthor)" }
        case .lookAround: return String(localized: "Look Around · Mappe")
        case .asset, nil: return nil
        }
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
                source = PlacePhotos.source(for: place.id)
                image = PlacePhotos.cachedImage(for: place, maxPixel: maxPixel)
                guard image == nil else { return }
                let loaded = await PlacePhotos.image(for: place, maxPixel: maxPixel)
                withAnimation(.easeOut(duration: 0.25)) { image = loaded }
            }
            .accessibilityHidden(true)
    }
}

/// The category artwork: gradient and the place's icon.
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
