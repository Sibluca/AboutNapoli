import SwiftUI
import SwiftData
import CoreLocation

/// Home: a tutto schermo il saluto e Pulcì davanti al golfo. Battigli il 5 e si apre Scopri, con uno zoom dalla mano.
/// I posti di oggi e gli itinerari stanno nell'Elenco della Mappa. Da qui parte anche il giro di Siri vicino a te.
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

    /// Larghezza / altezza del disegno di Napoli (`home_sfondo`).
    private static let backdropAspect: CGFloat = 1210.0 / 1300.0
    /// Dove finisce Pulcì sul disegno: il busto sfuma sopra la cupola e il Vesuvio (frazione dell'altezza).
    private static let pulciBottom: CGFloat = 0.62
    /// Quanto il disegno scende sotto la tab bar: il mare continua dietro il vetro.
    private static let underTabBar: CGFloat = 4

    private var streak: Int {
        Streak.count(completedDays: Streak.completedDays(decks))
    }

    private var pulciMessage: String {
        highFives == 0
            ? "Dammi il 5 e scopriamo posti nuovi!"
            : "Ancora un 5? Ti faccio vedere altri posti."
    }

    // MARK: - Body

    var body: some View {
        @Bindable var navigation = navigation
        NavigationStack(path: $navigation.homePath) {
            VStack(alignment: .leading, spacing: 0) {
                header
                    .padding(.horizontal, Theme.screenMargin)
                    .padding(.top, 8)
                GeometryReader { proxy in
                    scene(in: proxy.size)
                }
            }
            .background { Self.sky.ignoresSafeArea() }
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

    // MARK: - Scena

    /// Il cielo dietro tutta la pagina: il disegno ha il cielo trasparente e così continua fino in cima.
    private static let sky = LinearGradient(
        colors: [
            Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
                ? UIColor(red: 0.07, green: 0.09, blue: 0.17, alpha: 1)
                : UIColor(red: 0.87, green: 0.91, blue: 0.98, alpha: 1) }),
            Theme.background
        ],
        startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.6)
    )

    /// Pulcì davanti al golfo, grande quanto lo spazio sotto il saluto: il disegno di Napoli in basso,
    /// da bordo a bordo, e Pulcì che sfuma sopra la cupola e il Vesuvio.
    private func scene(in size: CGSize) -> some View {
        let width = size.width
        let backdropHeight = width / Self.backdropAspect
        let backdropTop = size.height + Self.underTabBar - backdropHeight
        let pulciBottom = backdropTop + backdropHeight * Self.pulciBottom
        let pulciWidth = min(max((pulciBottom - 16) * PulciHighFive.aspect, 200), width * 0.94)
        let pulciTop = max(pulciBottom - pulciWidth / PulciHighFive.aspect, 8)

        return ZStack(alignment: .topLeading) {
            Image("home_sfondo")
                .resizable()
                .scaledToFit()
                .frame(width: width, height: backdropHeight)
                // Il mare sfuma sotto la tab bar invece di finire con un taglio.
                .mask {
                    LinearGradient(stops: [.init(color: .black, location: 0.9), .init(color: .clear, location: 1)],
                                   startPoint: .top, endPoint: .bottom)
                }
                .offset(y: backdropTop)
                .accessibilityHidden(true)

            PulciHighFive(message: pulciMessage, onHighFive: openDiscover, size: pulciWidth)
                .padding(.horizontal, Theme.screenMargin / 2)
                .offset(y: pulciTop)
        }
        .frame(width: width, height: size.height, alignment: .topLeading)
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
