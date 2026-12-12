import SwiftUI

/// La card di Scopri: foto grande del posto, sotto il nome e una breve descrizione.
/// Si trascina a destra (salva) o a sinistra (passa); toccando la card si apre la scheda del posto.
struct PlaceCardView: View {
    let place: Place
    /// Es. "Ti piacciono i misteri", quando l'app ha capito i tuoi gusti.
    var reason: String? = nil
    /// "a 1,2 km", se la posizione è nota.
    var distance: String? = nil
    /// Da -1 (passo) a 1 (mi piace) mentre la card viene trascinata.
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
        .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.window, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.window, style: .continuous))
        .shadow(color: .black.opacity(0.10), radius: 20, y: 10)
        .accessibilityElement(children: .combine)
        .accessibilityHint(String(localized: "Tocca due volte per aprire la scheda del posto"))
    }

    /// Etichette sulla foto. Se non c'è spazio per entrambe, "Gemma nascosta" resta solo come icona.
    private var chips: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                if place.hiddenGem {
                    HiddenGemChip()
                }
                if let reason {
                    ImageChip(title: reason, symbol: "heart")
                }
            }
            HStack(spacing: 8) {
                if place.hiddenGem {
                    HiddenGemChip(iconOnly: true)
                }
                if let reason {
                    ImageChip(title: reason, symbol: "heart")
                }
            }
        }
        .padding(14)
    }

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

/// Etichetta in vetro scuro sopra una foto.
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

/// Mentre trascini: la foto si tinge e compare il cuore (destra) o la ✕ (sinistra).
struct SwipeFeedback: View {
    /// Da -1 a 1.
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
