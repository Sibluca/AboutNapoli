import SwiftUI

/// What to show under the title in a row.
enum PlaceRowDetail {
    /// "Rione Sanità · 45 min"
    case subtitle
    /// "Arte · 45 min": where the zone is already written above (saved places grouped by zone).
    case categorySubtitle
    /// "📅 sab 5 dic · 15:00" in the tint (periwinkle)
    case scheduled(Date)
    /// "✓ Visitato il 3 dic"
    case visited(Date)
}

/// A place's row in lists (saved places, "Quando ci vai?" sheet, discovered places).
struct PlaceRow<Trailing: View>: View {
    typealias Detail = PlaceRowDetail

    let place: Place
    let detail: Detail
    @ViewBuilder var trailing: () -> Trailing

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 12) {
            PlaceThumbnail(place: place, size: 40)

            VStack(alignment: .leading, spacing: 3) {
                Text(place.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 2)

                switch detail {
                case .subtitle:
                    Text(place.subtitle)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                case .categorySubtitle:
                    Text("\(place.category.name) · \(place.durationLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                case .scheduled(let date):
                    Label(DateFormatting.scheduled(date), systemImage: "calendar")
                        .labelStyle(CompactLabelStyle())
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Theme.accent)
                case .visited(let date):
                    Label(String(localized: "Visitato il \(DateFormatting.shortDay(date))"), systemImage: "checkmark.seal.fill")
                        .labelStyle(CompactLabelStyle())
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Theme.visited)
                }
            }

            Spacer(minLength: 8)
            trailing()
        }
        .padding(.vertical, 10)
    }
}

/// Icon and text close together even inside system lists (which would align the icons in a column).
private struct CompactLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon
            configuration.title
        }
    }
}

/// A row with nothing on the right.
extension PlaceRow where Trailing == EmptyView {
    init(place: Place, detail: Detail) {
        self.init(place: place, detail: detail, trailing: { EmptyView() })
    }
}

#Preview {
    if let place = PreviewData.store.places.first {
        VStack {
            PlaceRow(place: place, detail: .subtitle)
            PlaceRow(place: place, detail: .scheduled(.now.addingTimeInterval(86_400)))
            PlaceRow(place: place, detail: .visited(.now))
        }
        .padding()
    }
}
