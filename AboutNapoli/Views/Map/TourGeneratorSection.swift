import SwiftUI
import SwiftData
import CoreLocation

/// At the top of Elenco: Pulcì prepares tours that are always different, surprise or near you, following the filters.
/// The carousel shows six starting places, picked again at every visit: tap one and the tour starts
/// from there; "Un altro giro" prepares a new one (also inside the tour's sheet).
struct TourGeneratorSection: View {
    @Environment(PlaceStore.self) private var store
    @Environment(LocationService.self) private var location
    @Query private var saved: [SavedPlace]
    @Query private var swipes: [SwipeRecord]
    @Query private var visits: [VisitedPlace]
    @StoredItineraryPreferences private var preferences
    @AppStorage("tourGeneratorMode") private var mode: PulciItineraries.Mode = .surprise

    /// The starting places shown in the carousel.
    @State private var startIDs: [String] = []
    /// Where you were when the nearby places were picked: they are picked again only if you move.
    @State private var startsLocation: CLLocation?
    /// The starts of the last tours, so they are not proposed again right away.
    @State private var recent: [String] = []
    @State private var itinerary: Itinerary?
    @State private var showsNoTour = false

    /// Beyond this distance the "nearby" places are far anyway: say so.
    private static let farAway: CLLocationDistance = 5_000

    /// What Pulcì needs to pick the places.
    private var context: PulciItineraries.Context {
        PulciItineraries.Context(store: store, saved: saved, swipes: swipes, visits: visits)
    }

    private var startPlaces: [Place] {
        startIDs.compactMap { store.place(id: $0) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                DetailSectionTitle(text: String(localized: "Pulcì ti prepara un giro"))
                Spacer()
                ItineraryFiltersButton()
                    .font(.subheadline.weight(.semibold))
                    .tint(Theme.accent)
                    .frame(minHeight: 44)
            }

            Picker(String(localized: "Da dove parte il giro"), selection: $mode) {
                ForEach(PulciItineraries.Mode.allCases) { mode in
                    Text(mode.label).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            if NaplesWeather.shared.isRaining == true {
                rainNote
            }

            content
        }
        .onAppear { refreshStarts() }
        .onChange(of: mode) { _, _ in refreshStarts() }
        .onChange(of: preferences) { _, _ in refreshStarts() }
        .onChange(of: location.authorization) { _, _ in refreshStarts() }
        .onChange(of: location.lastLocation) { _, newLocation in
            guard mode == .nearby, let newLocation else { return }
            if let startsLocation, newLocation.distance(from: startsLocation) < 250, !startIDs.isEmpty { return }
            refreshStarts()
        }
        .sheet(item: $itinerary) { itinerary in
            ItineraryView(
                itinerary: itinerary,
                restart: { start, preferences in
                    PulciItineraries.startingAt(start, context: context, preferences: preferences)
                },
                another: { nextItinerary() }
            )
        }
        .alert(String(localized: "Nessun giro con questi filtri"), isPresented: $showsNoTour) {
            Button(String(localized: "OK"), role: .cancel) {}
        } message: {
            Text(String(localized: "Prova con più tempo, tappe un po' più distanti o con i mezzi."))
        }
    }

    // MARK: - Content

    /// Asks for the position, waits for it, or shows the carousel with "Un altro giro".
    @ViewBuilder
    private var content: some View {
        if mode == .nearby && !location.isAuthorized {
            locationNeeded
        } else if mode == .nearby && location.lastLocation == nil {
            Label(String(localized: "Cerco dove sei…"), systemImage: "location")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 120)
        } else if startPlaces.isEmpty {
            Text(String(localized: "Con questi filtri Pulcì non trova giri. Prova con più tempo, tappe un po' più distanti o con i mezzi."))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            if let note = distanceNote {
                Label(note, systemImage: "location")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            PlaceCarousel(places: startPlaces, height: 300) { place in
                open(from: place)
            }
            .id(startIDs)

            Button {
                if let next = nextItinerary() {
                    itinerary = next
                } else {
                    showsNoTour = true
                }
            } label: {
                Label(String(localized: "Un altro giro"), systemImage: "shuffle")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .tint(Theme.accent)
            .accessibilityHint(mode == .nearby ? String(localized: "Un giro nuovo vicino a te") : String(localized: "Un giro nuovo a sorpresa"))
        }
    }

    /// Near me without the location permission: explain and ask.
    private var locationNeeded: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "location.fill")
                .font(.title3)
                .foregroundStyle(Theme.accent)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 6) {
                Text(String(localized: "Per i giri vicino a te serve la posizione"))
                    .font(.subheadline.weight(.semibold))
                Text(String(localized: "Pulcì la usa solo per scegliere da dove partire: non esce dal telefono."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                LocationPermissionButton()
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardBackground()
    }

    /// When it rains the tours are made of indoor places: say so, with the weather data credit.
    private var rainNote: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label(String(localized: "Piove a Napoli: i giri passano per musei, chiese, catacombe e posti al coperto"), systemImage: "cloud.rain.fill")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(String(localized: "Meteo di Open-Meteo.com"))
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .padding(.leading, 30)
        }
        .accessibilityElement(children: .combine)
    }

    /// Near me but far from Naples: the proposed places are still the closest, and it says so.
    private var distanceNote: String? {
        guard mode == .nearby, let here = location.lastLocation, let first = startPlaces.first else { return nil }
        let meters = first.location.distance(from: here)
        guard meters > Self.farAway else { return nil }
        let kilometers = Int((meters / 1000).rounded())
        return String(localized: "Sei a \(kilometers) km da questi posti: sono i più vicini a te.")
    }

    // MARK: - Actions

    /// Picks the starting places again: on surprise they change at every visit, near you only if you move.
    private func refreshStarts() {
        let here = location.lastLocation
        startIDs = PulciItineraries.starts(mode: mode, here: here, context: context, preferences: preferences).map(\.id)
        startsLocation = here
    }

    /// You tap a carousel place: a tour starting from there, a bit different every time.
    private func open(from place: Place) {
        guard let next = PulciItineraries.startingAt(place, context: context, preferences: preferences) else {
            showsNoTour = true
            return
        }
        remember(next)
        itinerary = next
    }

    /// A new tour in the chosen mode, not starting from where the last tours started.
    private func nextItinerary() -> Itinerary? {
        let next = PulciItineraries.generate(mode: mode, here: location.lastLocation, avoiding: recent,
                                             context: context, preferences: preferences)
        if let next { remember(next) }
        return next
    }

    /// Remembers the tour's first stop among the last six starts.
    private func remember(_ itinerary: Itinerary) {
        guard let first = itinerary.stops.first?.id else { return }
        recent = Array(([first] + recent.filter { $0 != first }).prefix(6))
    }
}
