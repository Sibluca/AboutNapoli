import SwiftUI

/// The search bar at the top of the Mappa tab, with the "Vicino a me" button next to it.
/// It searches all the app's places by name, zone or category.
struct MapSearchBar: View {
    @Binding var query: String
    var isFocused: FocusState<Bool>.Binding
    var onNearby: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                TextField(String(localized: "Cerca un posto"), text: $query)
                    .focused(isFocused)
                    .submitLabel(.search)
                    .autocorrectionDisabled()
                if !query.isEmpty {
                    Button {
                        query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(String(localized: "Cancella la ricerca"))
                }
            }
            .font(.body)
            .padding(.horizontal, 14)
            .frame(height: 48)
            .glassSurface(in: Capsule(), interactive: true)

            if isFocused.wrappedValue {
                Button {
                    query = ""
                    isFocused.wrappedValue = false
                } label: {
                    Text(String(localized: "Annulla"))
                        .font(.body)
                        .foregroundStyle(Theme.accent)
                        .padding(.horizontal, 14)
                        .frame(height: 48)
                        .glassSurface(in: Capsule(), interactive: true)
                }
                .buttonStyle(.plain)
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                Button(action: onNearby) {
                    Label(String(localized: "Vicino a me"), systemImage: "location.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .padding(.horizontal, 14)
                        .frame(height: 48)
                        .glassSurface(in: Capsule(), interactive: true)
                }
                .buttonStyle(.plain)
                .accessibilityHint(String(localized: "Mostra i posti a pochi minuti a piedi da te"))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isFocused.wrappedValue)
    }
}

/// The search results under the bar: tap a place to open its detail page.
struct MapSearchResults: View {
    let results: [Place]
    let savedIDs: Set<String>
    var onOpen: (Place) -> Void

    var body: some View {
        VStack(spacing: 0) {
            if results.isEmpty {
                Text(String(localized: "Nessun posto con questo nome."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
            } else if results.count <= 5 {
                // Few results: the box is as tall as needed.
                rows
            } else {
                ScrollView { rows }
                    .frame(height: 340)
                    .scrollBounceBehavior(.basedOnSize)
            }
        }
        .cardBackground()
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 16, y: 6)
    }

    private var rows: some View {
        LazyVStack(spacing: 0) {
            ForEach(results) { place in
                Button {
                    onOpen(place)
                } label: {
                    HStack(spacing: 12) {
                        PlaceThumbnail(place: place, size: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(place.title)
                                .font(.body.weight(.semibold))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Text("\(place.category.name) · \(place.zone.name)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 4)
                        if savedIDs.contains(place.id) {
                            Image(systemName: "heart.fill")
                                .foregroundStyle(Theme.accent)
                                .accessibilityLabel(String(localized: "Salvato"))
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if place.id != results.last?.id {
                    Divider().padding(.leading, 66)
                }
            }
        }
    }

    /// Places whose name, zone or category contains the text, ignoring accents and capitals;
    /// those whose name starts with the text come first.
    static func search(_ query: String, in places: [Place]) -> [Place] {
        let needle = fold(query.trimmingCharacters(in: .whitespaces))
        guard !needle.isEmpty else { return [] }
        let matches = places.filter { place in
            fold(place.title).contains(needle) || fold(place.zone.name).contains(needle) || fold(place.category.name).contains(needle)
        }
        return matches.sorted { lhs, rhs in
            let left = fold(lhs.title).hasPrefix(needle), right = fold(rhs.title).hasPrefix(needle)
            return left != right ? left : lhs.title < rhs.title
        }
    }

    /// The text without accents and capitals, for comparisons.
    private static func fold(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "it_IT"))
    }
}

/// Round icon with the count on the side of the map: the legend of one kind of dot, which shows or hides them.
struct PinFilterButton: View {
    let state: PinState
    let title: String
    let count: Int
    @Binding var isOn: Bool

    var body: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { isOn.toggle() }
        } label: {
            VStack(spacing: 2) {
                PinDot(state: state, size: 22)
                    .saturation(isOn ? 1 : 0)
                Text("\(count)")
                    .font(.caption.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
            }
            .opacity(isOn ? 1 : 0.45)
            .frame(width: 52, height: 56)
            .glassSurface(in: RoundedRectangle(cornerRadius: 18, style: .continuous), interactive: true)
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityLabel("\(title), \(count)")
        .accessibilityValue(isOn ? String(localized: "Mostrati sulla mappa") : String(localized: "Nascosti"))
        .accessibilityHint(String(localized: "Mostra o nasconde questi posti"))
    }
}
