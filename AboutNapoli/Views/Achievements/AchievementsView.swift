import SwiftUI
import SwiftData

/// Achievements: the day streak, the numbers, the map of the zones that fill with color as you visit,
/// the collections (categories and the like) and the discovered places.
/// It opens from the trophy in Scopri and from the streak in Discover.
struct AchievementsView: View {
    @Environment(PlaceStore.self) private var store
    @Environment(AppNavigation.self) private var navigation
    @Query private var saved: [SavedPlace]
    @Query(sort: \VisitedPlace.visitedAt, order: .reverse) private var visits: [VisitedPlace]
    @Query private var swipes: [SwipeRecord]
    @Query private var decks: [DailyDeck]

    private var visitedIDs: Set<String> { Set(visits.map(\.placeID)) }

    private var completedDays: Set<Date> { Streak.completedDays(decks) }

    /// Your favourite categories, from choices and visits.
    private var favorites: [PlaceCategory] {
        Recommender.favoriteCategories(
            scores: Recommender.categoryScores(swipes: swipes, visits: visits, store: store)
        )
    }

    var body: some View {
        let zones = BadgeCatalog.zones(visitedIDs: visitedIDs, places: store.places)
        let collections = BadgeCatalog.collections(visitedIDs: visitedIDs, places: store.places)

        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                VStack(alignment: .leading, spacing: 12) {
                    StreakCard(
                        count: Streak.count(completedDays: completedDays),
                        week: Streak.week(completedDays: completedDays)
                    )

                    HStack(spacing: 10) {
                        StatPill(value: saved.count, label: String(localized: "Salvati"), symbol: "heart.fill")
                        StatPill(value: visits.count, label: String(localized: "Visitati"), symbol: "checkmark.seal.fill")
                        StatPill(value: zones.filter(\.isExplored).count, label: String(localized: "Esplorate"), symbol: "map.fill")
                    }

                    if !favorites.isEmpty {
                        Label(String(localized: "Ti piacciono: ") + favorites.map(\.name).joined(separator: ", "), systemImage: "heart")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                ZoneMapSection(
                    progress: zones,
                    visitedPlaces: visits.compactMap { store.place(id: $0.placeID) }
                )

                collectionsSection(collections)

                DiscoveredSection()

                savedLink
            }
            .padding(.horizontal, Theme.screenMargin)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .background(Theme.background)
        .navigationTitle(String(localized: "Traguardi"))
        .navigationBarTitleDisplayMode(.large)
    }

    /// The collections as a list, with the count always visible: no half-empty grid.
    private func collectionsSection(_ badges: [Badge]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            DetailSectionTitle(text: String(localized: "Collezioni"), detail: String(localized: "\(badges.filter(\.isUnlocked).count) su \(badges.count)"))

            VStack(spacing: 0) {
                ForEach(badges) { badge in
                    CollectionRow(badge: badge)
                    if badge.id != badges.last?.id {
                        Divider().padding(.leading, 58)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 4)
            .cardBackground()
        }
    }

    /// The saved places live in the Elenco tab: one tap away from here.
    private var savedLink: some View {
        Button {
            navigation.tab = .list
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "heart.fill")
                    .font(.title3)
                    .foregroundStyle(Theme.accent)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "I tuoi posti salvati"))
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(saved.isEmpty ? String(localized: "Metti «Mi piace» in Scopri") : String(localized: "\(saved.count) nella scheda Mappa"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                DisclosureChevron()
            }
            .padding(16)
            .cardBackground()
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
    }
}

#Preview {
    NavigationStack {
        AchievementsView()
    }
    .previewEnvironment()
}
