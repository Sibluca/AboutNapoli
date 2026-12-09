import SwiftUI
import SwiftData
import CoreLocation

/// Home: Pulcì chiede il 5 per preparare un itinerario; la finestra dei posti di oggi apre Scopri con uno zoom.
struct HomeView: View {
    @Environment(\.modelContext) private var context
    @Environment(PlaceStore.self) private var store
    @Environment(AppNavigation.self) private var navigation
    @Environment(LocationService.self) private var location
    @Query private var decks: [DailyDeck]
    @Query private var saved: [SavedPlace]
    @Query private var swipes: [SwipeRecord]
    @Query private var visits: [VisitedPlace]

    @Namespace private var zoom
    @State private var itinerary: Itinerary?
    @State private var highFives = 0
    @StoredItineraryPreferences private var itineraryPreferences

    // MARK: - Stato derivato

    private var today: DailyDeck? {
        let day = Calendar.current.startOfDay(for: .now)
        return decks.first { $0.day == day }
    }

    /// Nel carosello: i posti di oggi ancora da scegliere; se sono finiti, tutti e tre.
    private var carouselPlaces: [Place] {
        guard let today else { return [] }
        let ids = today.remainingIDs.isEmpty ? today.placeIDs : today.remainingIDs
        return ids.compactMap { store.place(id: $0) }
    }

    private var streak: Int {
        Streak.count(completedDays: Streak.completedDays(decks))
    }

    /// Quanti posti di oggi restano da scegliere. Finiti quelli non compare niente:
    /// in Scopri si continua con altri posti, senza limiti.
    private var todayStatus: String? {
        guard let today, !today.isCompleted else { return nil }
        let remaining = today.remainingIDs.count
        return remaining == 1 ? "Ne resta 1" : "Ne restano \(remaining)"
    }

    private var isRaining: Bool { NaplesWeather.shared.isRaining == true }

    private var pulciMessage: String {
        if isRaining {
            return highFives == 0
                ? "Piove! Dammi il 5 e ti porto al coperto."
                : "Ancora un 5? Un altro giro al riparo."
        }
        return highFives == 0
            ? "Dammi il 5 se vuoi un itinerario!"
            : "Ancora un 5? Ti preparo un altro giro."
    }

    // MARK: - Body

    var body: some View {
        @Bindable var navigation = navigation
        NavigationStack(path: $navigation.homePath) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header
                        .padding(.top, 8)

                    // Pulcì davanti al golfo: nuvole, la collina con la cupola, il Vesuvio e Castel dell'Ovo.
                    // Lo sfondo va da bordo a bordo e sotto Pulcì si vede il mare.
                    ZStack(alignment: .topLeading) {
                        Image("home_sfondo")
                            .resizable()
                            .scaledToFit()
                            // Il mare sfuma nella pagina invece di finire con un taglio.
                            .mask {
                                LinearGradient(stops: [.init(color: .black, location: 0.9), .init(color: .clear, location: 1)],
                                               startPoint: .top, endPoint: .bottom)
                            }
                            .padding(.horizontal, -Theme.screenMargin)
                            .accessibilityHidden(true)
                        PulciHighFive(message: pulciMessage, onHighFive: proposeItinerary)
                    }
                    .padding(.top, 12)

                    if isRaining {
                        rainNote
                            .padding(.top, 10)
                    }

                    todaySection
                        .padding(.top, 18)
                }
                .padding(.horizontal, Theme.screenMargin)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .background(Theme.background)
            .navigationTitle("Home")
            .toolbar(.hidden, for: .navigationBar)
            .appDestinations(zoom: zoom)
            .sheet(item: $itinerary) { itinerary in
                // Con i filtri nuovi: un giro nella stessa zona, se c'è, altrimenti il primo proposto.
                ItineraryView(itinerary: itinerary) { preferences in
                    let options = suggestions(with: preferences)
                    return options.first { $0.zone == itinerary.zone } ?? options.first
                }
            }
            .onAppear {
                _ = DailyPlanner.todayDeck(context: context, store: store)
            }
            .task { await NaplesWeather.shared.refresh() }
            .onChange(of: IntentRouter.shared.request, initial: true) { _, request in
                guard request == .nearbyTour else { return }
                IntentRouter.shared.request = nil
                proposeNearbyItinerary()
            }
        }
    }

    // MARK: - Sezioni

    /// Con la pioggia i giri sono fatti di posti al chiuso: lo si dice, con il credito dei dati meteo.
    private var rainNote: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label("Piove a Napoli: musei, chiese, catacombe e posti al coperto", systemImage: "cloud.rain.fill")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
            Text("Meteo di Open-Meteo.com")
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .padding(.leading, 30)
        }
        .accessibilityElement(children: .combine)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(DateFormatting.greeting())
                    .font(.largeTitle.bold())
                    .foregroundStyle(.primary)
                    .accessibilityAddTraits(.isHeader)
                Text(DateFormatting.longDay(.now))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            StreakButton(count: streak) {
                navigation.push(.achievements)
            }
        }
    }

    private var todaySection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("I posti di oggi")
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if let todayStatus {
                    Text(todayStatus)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            if carouselPlaces.isEmpty {
                ContentUnavailableView(
                    "Nessun posto da mostrare",
                    systemImage: "map",
                    description: Text("Controlla che places.json sia nel target dell'app.")
                )
                .frame(height: 300)
            } else {
                PlaceCarousel(places: carouselPlaces, height: 300) { place in
                    navigation.push(.discover(startPlaceID: place.id))
                }
                .zoomTransitionSource(id: ZoomSource.today, in: zoom)
            }
        }
    }

    // MARK: - Azioni

    /// "Dammi un giro vicino a me" da Siri: il giro con i posti più vicini a te. La posizione può arrivare
    /// un attimo dopo l'apertura dell'app: si aspetta qualche secondo, poi si propone il solito giro.
    private func proposeNearbyItinerary() {
        Task { @MainActor in
            for _ in 0..<8 where location.lastLocation == nil && location.isAuthorized {
                try? await Task.sleep(for: .milliseconds(400))
            }
            if let here = location.lastLocation, let nearby = nearbyItinerary(from: here) {
                itinerary = nearby
            } else {
                proposeItinerary()
            }
        }
    }

    /// Batti il 5: un itinerario con i tuoi salvati o, se non bastano, un giro pronto sui tuoi gusti.
    /// Ogni 5 in più propone il giro successivo.
    private func proposeItinerary() {
        let options = suggestions(with: itineraryPreferences)
        guard !options.isEmpty else { return }
        itinerary = options[highFives % options.count]
        highFives += 1
    }
}

extension HomeView {
    /// Il giro a piedi che comincia più vicino a te, con i posti nel raggio di "Vicino a me".
    fileprivate func nearbyItinerary(from here: CLLocation) -> Itinerary? {
        let close = NearbySheet.nearby(store.places, from: here)
        func distance(_ itinerary: Itinerary) -> CLLocationDistance {
            itinerary.stops.map { $0.location.distance(from: here) }.min() ?? .greatestFiniteMagnitude
        }
        return ItineraryPlanner.itineraries(for: close, preferences: itineraryPreferences)
            .min { distance($0) < distance($1) }
    }

    /// I giri da proporre con i filtri scelti: prima quelli con i tuoi salvati, poi quelli pronti sui tuoi gusti.
    /// Con la pioggia solo posti al chiuso (musei, chiese, catacombe…); se così non c'è nessun giro, quelli di sempre.
    fileprivate func suggestions(with preferences: ItineraryPreferences) -> [Itinerary] {
        let savedPlaces = saved.compactMap { store.place(id: $0.placeID) }
        func plan(_ keep: (Place) -> Bool) -> [Itinerary] {
            ItineraryPlanner.suggestions(
                saved: savedPlaces.filter(keep),
                places: store.places.filter(keep),
                scores: Recommender.categoryScores(swipes: swipes, visits: visits, store: store),
                visitedIDs: Set(visits.map(\.placeID)),
                preferences: preferences
            )
        }
        if NaplesWeather.shared.isRaining == true {
            let indoor = plan { $0.info?.indoor == true }
            if !indoor.isEmpty { return indoor }
        }
        return plan { _ in true }
    }
}

/// In alto a destra: la serie di giorni e l'accesso ai traguardi.
private struct StreakButton: View {
    let count: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: count > 0 ? "flame.fill" : "trophy.fill")
                    .foregroundStyle(count > 0 ? Theme.flame : Theme.accent)
                if count > 0 {
                    Text("\(count)")
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(.primary)
                }
            }
            .padding(.horizontal, count > 0 ? 14 : 0)
            .frame(minWidth: 44, minHeight: 44)
            .glassSurface(in: Capsule(), interactive: true)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(count > 0 ? "Traguardi. Serie di \(Streak.label(count))" : "Traguardi")
    }
}

#Preview {
    HomeView()
        .environment(AppNavigation())
        .previewEnvironment()
}
