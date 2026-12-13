import SwiftUI
import SwiftData
import CoreLocation

/// Discover (the first tab): full screen, the greeting and Pulcì in front of the gulf of Naples, by day or by night
/// following the iPhone's appearance. Give him a high five and Scopri opens, zooming out of the hand.
/// The tours live in the Elenco tab. The Siri tour near you starts from here too.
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

    /// Title and date on the sky: night blue and blue-violet by day, white and lavender by night (from the mockups).
    private static let titleColor = Color(light: 0x0B1030, dark: 0xF9FAFC)
    private static let dateColor = Color(light: 0x4D64A3, dark: 0xAAA8F3)

    /// Days in a row with the day's places finished.
    private var streak: Int {
        Streak.count(completedDays: Streak.completedDays(decks))
    }

    /// The speech bubble: another line after the first high five.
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
                    Image("home_scene")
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
                // With the new filters: a tour in the same zone if there is one, otherwise the first proposed.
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

    // MARK: - Greeting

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

    // MARK: - Actions

    /// High five: Scopri, the swipe page, opens with today's places.
    private func openDiscover() {
        highFives += 1
        navigation.push(.discover)
    }

    /// "Dammi un giro vicino a me" from Siri: the tour with the places closest to you. The position may arrive
    /// a moment after the app opens: wait a few seconds, then propose the first ready-made tour.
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
    /// The walking tour that starts closest to you, with the places within the "Vicino a me" radius.
    fileprivate func nearbyItinerary(from here: CLLocation) -> Itinerary? {
        let close = NearbySheet.nearby(store.places, from: here)
        func distance(_ itinerary: Itinerary) -> CLLocationDistance {
            itinerary.stops.map { $0.location.distance(from: here) }.min() ?? .greatestFiniteMagnitude
        }
        return ItineraryPlanner.itineraries(for: close, preferences: itineraryPreferences)
            .min { distance($0) < distance($1) }
    }

    /// Pulcì's tours with the given filters.
    fileprivate func suggestions(with preferences: ItineraryPreferences) -> [Itinerary] {
        PulciItineraries.suggestions(
            context: PulciItineraries.Context(store: store, saved: saved, swipes: swipes, visits: visits),
            preferences: preferences
        )
    }
}

/// Top right: the day streak and the way to the Achievements.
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
            // Solid white even at night, as in the drawing: it stands out against the sky.
            .background(Color.white, in: Capsule())
            .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(count > 0 ? String(localized: "Traguardi. Serie di \(Streak.label(count))") : String(localized: "Traguardi"))
    }
}

#Preview {
    HomeView()
        .previewEnvironment()
}
