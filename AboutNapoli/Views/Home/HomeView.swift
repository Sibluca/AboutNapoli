import SwiftUI
import SwiftData
import CoreLocation

/// Discover (la prima scheda): a tutto schermo il saluto e Pulcì davanti al golfo di Napoli, di giorno o di notte
/// secondo l'aspetto dell'iPhone. Battigli il 5 e si apre Scopri, con uno zoom dalla mano.
/// Gli itinerari stanno nella scheda Elenco. Da qui parte anche il giro di Siri vicino a te.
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

    /// Titolo e data sul cielo: blu notte e blu-viola di giorno, bianco e lavanda di notte (dai mockup).
    private static let titleColor = Color(light: 0x0B1030, dark: 0xF9FAFC)
    private static let dateColor = Color(light: 0x4D64A3, dark: 0xAAA8F3)

    private var streak: Int {
        Streak.count(completedDays: Streak.completedDays(decks))
    }

    private var pulciMessage: String {
        highFives == 0
            ? String(localized: "Dammi il 5 e scopriamo posti nuovi!")
            : String(localized: "Ancora un 5? Ti faccio vedere altri posti.")
    }

    // MARK: - Body

    var body: some View {
        @Bindable var navigation = navigation
        NavigationStack(path: $navigation.homePath) {
            GeometryReader { proxy in
                let frame = PulciHighFive.frame(filling: proxy.size)
                ZStack(alignment: .topLeading) {
                    Image("home_scena")
                        .resizable()
                        .frame(width: frame.width, height: frame.height)
                        .offset(x: frame.minX, y: frame.minY)
                        .accessibilityHidden(true)
                    PulciHighFive(message: pulciMessage, onHighFive: openDiscover, frame: frame)
                }
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
                .clipped()
            }
            .ignoresSafeArea()
            .overlay(alignment: .top) {
                header
                    .padding(.horizontal, Theme.screenMargin)
                    .padding(.top, 8)
            }
            .navigationTitle(String(localized: "Discover"))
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

    // MARK: - Saluto

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(DateFormatting.greeting())
                    .font(.largeTitle.bold())
                    .foregroundStyle(Self.titleColor)
                    .accessibilityAddTraits(.isHeader)
                Text(DateFormatting.longDay(.now))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Self.dateColor)
            }
            Spacer(minLength: 8)
            StreakButton(count: streak) {
                navigation.push(.achievements)
            }
        }
    }

    // MARK: - Azioni

    /// Batti il 5: si apre Scopri, la pagina degli swipe, dai posti di oggi.
    private func openDiscover() {
        highFives += 1
        navigation.push(.discover(startPlaceID: nil))
    }

    /// "Dammi un giro vicino a me" da Siri: il giro con i posti più vicini a te. La posizione può arrivare
    /// un attimo dopo l'apertura dell'app: si aspetta qualche secondo, poi si propone il primo giro pronto.
    private func proposeNearbyItinerary() {
        Task { @MainActor in
            for _ in 0..<8 where location.lastLocation == nil && location.isAuthorized {
                try? await Task.sleep(for: .milliseconds(400))
            }
            if let here = location.lastLocation, let nearby = nearbyItinerary(from: here) {
                itinerary = nearby
            } else {
                itinerary = suggestions(with: itineraryPreferences).first
            }
        }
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

    fileprivate func suggestions(with preferences: ItineraryPreferences) -> [Itinerary] {
        PulciItineraries.suggestions(
            context: PulciItineraries.Context(store: store, saved: saved, swipes: swipes, visits: visits),
            preferences: preferences
        )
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
                    .font(.title3)
                    .foregroundStyle(Theme.flame)
                if count > 0 {
                    Text("\(count)")
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(Color(hex: 0x0B1030))
                }
            }
            .padding(.horizontal, count > 0 ? 16 : 0)
            .frame(minWidth: 56, minHeight: 56)
            // Bianco pieno anche di notte, come nel disegno: si stacca dal cielo.
            .background(Color.white, in: Capsule())
            .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(count > 0 ? String(localized: "Traguardi. Serie di \(Streak.label(count))") : String(localized: "Traguardi"))
    }
}

#Preview {
    HomeView()
        .environment(AppNavigation())
        .previewEnvironment()
}
