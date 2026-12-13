import SwiftUI

/// The Scopri card: the place's large photo, with the name and a short description below.
/// It is dragged right (save) or left (skip); tapping the card opens the place's detail page.
struct PlaceCardView: View {
    let place: Place
    /// E.g. "Ti piacciono i misteri", once the app has learned your tastes.
    var reason: String? = nil
    /// "a 1,2 km", when the position is known.
    var distance: String? = nil
    /// From -1 (skip) to 1 (like) while the card is dragged.
    var swipeProgress: CGFloat = 0

    @Environment(\.zoomNamespace) private var zoom

    var body: some View {
        VStack(spacing: 0) {
            PlaceArtwork(place: place, iconSize: 120, attributionAlignment: .bottomTrailing)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay(alignment: .topLeading) { chips }
                .overlay { SwipeFeedback(progress: swipeProgress) }
                .clipShape(UnevenRoundedRectangle(
                    topLeadingRadius: Theme.Radius.window,
                    bottomLeadingRadius: 0,
                    bottomTrailingRadius: 0,
                    topTrailingRadius: Theme.Radius.window,
                    style: .continuous
                ))
                .zoomSource(.place(place.id), in: zoom)

            details
        }
        .cardBackground(cornerRadius: Theme.Radius.window)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.window, style: .continuous))
        .shadow(color: .black.opacity(0.10), radius: 20, y: 10)
        .accessibilityElement(children: .combine)
        .accessibilityHint(String(localized: "Tocca due volte per aprire la scheda del posto"))
    }

    /// Labels on the photo. When both do not fit, "Gemma nascosta" stays as an icon only.
    private var chips: some View {
        ViewThatFits(in: .horizontal) {
            chipRow(compactGem: false)
            chipRow(compactGem: true)
        }
        .padding(14)
    }

    /// The hidden-gem chip (full or icon only) and the taste reason.
    private func chipRow(compactGem: Bool) -> some View {
        HStack(spacing: 8) {
            if place.hiddenGem {
                HiddenGemChip(iconOnly: compactGem)
            }
            if let reason {
                ImageChip(title: reason, symbol: "heart")
            }
        }
    }

    /// Name, summary and "category · zone · duration · distance".
    private var details: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(place.title)
                .font(.title2.bold())
                .foregroundStyle(.primary)
                .lineLimit(2)

            Text(place.summary)
                .font(.callout)
                .foregroundStyle(.secondary)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)

            Label(metaLine, systemImage: place.category.symbol)
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
                .padding(.top, 4)
        }
        .padding(.horizontal, 18)
        .padding(.top, 16)
        .padding(.bottom, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// "Storia · Rione Sanità · 45 min · a 1,2 km"
    private var metaLine: String {
        var parts = [place.category.name, place.zone.name, place.durationLabel]
        if let distance { parts.append(distance) }
        return parts.joined(separator: " · ")
    }
}

/// A dark glass label on top of a photo.
struct ImageChip: View {
    let title: String
    let symbol: String
    var iconOnly = false

    var body: some View {
        Label(title, systemImage: symbol)
            .labelStyle(ChipLabelStyle(iconOnly: iconOnly))
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.white)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, iconOnly ? 0 : 12)
            .frame(minWidth: 32)
            .frame(height: 32)
            .glassSurface(in: Capsule())
            .environment(\.colorScheme, .dark)
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}

/// Icon and title, or the icon alone for the compact "Gemma nascosta".
private struct ChipLabelStyle: LabelStyle {
    let iconOnly: Bool

    func makeBody(configuration: Configuration) -> some View {
        if iconOnly {
            configuration.icon
                .accessibilityLabel(Text(String(localized: "Gemma nascosta")))
        } else {
            HStack(spacing: 6) {
                configuration.icon
                configuration.title
            }
        }
    }
}

/// While you drag: the photo takes a tint and the heart (right) or the ✕ (left) appears.
struct SwipeFeedback: View {
    /// From -1 to 1.
    let progress: CGFloat

    var body: some View {
        let isLike = progress > 0
        let amount = min(abs(progress), 1)
        ZStack {
            (isLike ? Theme.accent : Color.black)
                .opacity(0.32 * amount)
            Image(systemName: isLike ? "heart.fill" : "xmark")
                .font(.system(size: 40, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 92, height: 92)
                .background(isLike ? Theme.accent : Color.black.opacity(0.55), in: Circle())
                .scaleEffect(0.6 + 0.4 * amount)
                .opacity(amount)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

#Preview {
    if let place = PreviewData.store.places.first {
        PlaceCardView(place: place, reason: String(localized: "Ti piacciono i misteri"), distance: String(localized: "a 1,2 km"), swipeProgress: 0)
            .frame(height: 520)
            .padding()
            .background(Theme.background)
    }
}
