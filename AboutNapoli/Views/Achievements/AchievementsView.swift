import SwiftUI
import SwiftData

/// Traguardi: la serie di giorni, i numeri, la mappa delle zone che si colorano con le visite,
/// le collezioni (categorie e simili) e i posti scoperti.
/// Si apre dal cerchio con il trofeo in Scopri e dalla serie in Home.
struct AchievementsView: View {
    @Environment(PlaceStore.self) private var store
    @Environment(AppNavigation.self) private var navigation
    @Query private var saved: [SavedPlace]
    @Query(sort: \VisitedPlace.visitedAt, order: .reverse) private var visits: [VisitedPlace]
    @Query private var swipes: [SwipeRecord]
    @Query private var decks: [DailyDeck]

    private var visitedIDs: Set<String> { Set(visits.map(\.placeID)) }

    private var completedDays: Set<Date> { Streak.completedDays(decks) }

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

    /// Le collezioni in elenco, con il conto sempre in vista: niente griglia mezza vuota.
    private func collectionsSection(_ badges: [Badge]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                DetailSectionTitle(text: String(localized: "Collezioni"))
                Spacer()
                Text(String(localized: "\(badges.filter(\.isUnlocked).count) su \(badges.count)"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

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
            .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
        }
    }

    /// I salvati vivono nella scheda Elenco: da qui ci si arriva in un tocco.
    private var savedLink: some View {
        Button {
            navigation.show(.list)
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
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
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
