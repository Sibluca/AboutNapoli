import SwiftUI
import SwiftData
import MapKit
import CoreLocation

/// The Mappa tab: all saved and visited places on the Apple map, one kind of dot per state.
/// At the top, search over all places and "Vicino a me"; on the side, the Salvati and Visitati icons with their count.
/// Tapping a dot brings out the photo; tapping the photo opens the place's detail page.
/// Pulcì's tours, the saved places and the outings are in the Elenco tab (`ListTab`).
struct MapTab: View {

    @Environment(AppNavigation.self) private var navigation
    @Environment(PlaceStore.self) private var store
    @Environment(LocationService.self) private var location
    @Query private var saved: [SavedPlace]
    @Query private var visits: [VisitedPlace]

    @Namespace private var zoom
    @State private var showSaved = true
    @State private var showVisited = true
    /// It always starts from Naples: the app's places and events are all around the gulf, no need to see the whole of Italy.
    @State private var position: MapCameraPosition = .region(MapTab.naples)
    @State private var didFrame = false
    @State private var query = ""
    @FocusState private var isSearching: Bool
    /// The nearby places, while "Vicino a me" is on.
    @State private var nearbyPlaces: [Place]?
    @State private var showsNearby = false

    // MARK: - Dots

    private var savedIDs: Set<String> { Set(saved.map(\.placeID)) }
    private var visitedIDs: Set<String> { Set(visits.map(\.placeID)) }

    /// One dot per place: when it is also visited, the check mark wins.
    private var pins: [PlacePin] {
        let ids = savedIDs.union(visitedIDs)
        return ids.compactMap { id -> PlacePin? in
            guard let place = store.place(id: id) else { return nil }
            let isVisited = visitedIDs.contains(id)
            let isSaved = savedIDs.contains(id)
            if isVisited && showVisited { return PlacePin(place: place, state: .visited) }
            if isSaved && showSaved { return PlacePin(place: place, state: .saved) }
            return nil
        }
        .sorted { $0.place.latitude > $1.place.latitude }
        + nearbyPins(excluding: ids)
    }

    /// The nearby places that are not already on the map as saved or visited.
    private func nearbyPins(excluding ids: Set<String>) -> [PlacePin] {
        (nearbyPlaces ?? []).filter { !ids.contains($0.id) }.map { PlacePin(place: $0, state: .nearby) }
    }

    /// The first 30 places matching the search.
    private var searchResults: [Place] {
        Array(MapSearchResults.search(query, in: store.places).prefix(30))
    }

    // MARK: - Body

    var body: some View {
        @Bindable var navigation = navigation
        NavigationStack(path: $navigation.mapPath) {
            mapContent
                .navigationTitle(String(localized: "Mappa"))
                .navigationBarTitleDisplayMode(.inline)
                .appDestinations(zoom: zoom)
        }
    }

    // MARK: - Map

    private var mapContent: some View {
        PlacePinMap(pins: pins, position: $position) { place in
            navigation.push(.place(id: place.id))
        }
        .mapConnectionNotice(alignment: .top, padding: EdgeInsets(top: 12, leading: 76, bottom: 12, trailing: 12))
        .ignoresSafeArea(edges: .bottom)
        // The icons and results sit in the part of the map below the search bar.
        .overlay(alignment: .topLeading) {
            VStack(spacing: 10) {
                PinFilterButton(state: .saved, title: String(localized: "Salvati"), count: saved.count, isOn: $showSaved)
                PinFilterButton(state: .visited, title: String(localized: "Visitati"), count: visits.count, isOn: $showVisited)
                if nearbyPlaces != nil {
                    Button {
                        withAnimation { nearbyPlaces = nil }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.primary)
                            .frame(width: 52, height: 44)
                            .glassSurface(in: RoundedRectangle(cornerRadius: 18, style: .continuous), interactive: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(String(localized: "Togli i posti vicini dalla mappa"))
                }
            }
            .padding(.leading, Theme.screenMargin)
            .padding(.top, 8)
        }
        .overlay(alignment: .top) {
            if !query.isEmpty {
                MapSearchResults(results: searchResults, savedIDs: savedIDs) { place in
                    query = ""
                    isSearching = false
                    navigation.push(.place(id: place.id))
                }
                .padding(.horizontal, Theme.screenMargin)
                .padding(.top, 8)
                .transition(.opacity)
            }
        }
        // The search takes room from the top of the map: the system controls sit below the bar.
        .safeAreaInset(edge: .top, spacing: 0) {
            MapSearchBar(query: $query, isFocused: $isSearching, onNearby: startNearby)
                .padding(.horizontal, Theme.screenMargin)
                .padding(.top, 8)
                .padding(.bottom, 4)
        }
        .sheet(isPresented: $showsNearby) {
            NearbySheet(
                places: nearbyPlaces ?? [],
                origin: location.lastLocation,
                isDenied: location.isDenied
            ) { place in
                showsNearby = false
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(400))
                    navigation.push(.place(id: place.id))
                }
            }
        }
        .onChange(of: location.lastLocation) { _, newLocation in
            // The position arrives after the permission: compute the nearby places as soon as it is there.
            if showsNearby, nearbyPlaces?.isEmpty ?? true, let newLocation { fillNearby(from: newLocation) }
        }
        .overlay(alignment: .bottom) {
            if savedIDs.isEmpty && visitedIDs.isEmpty {
                emptyCard
                    .padding(.horizontal, Theme.screenMargin)
                    .padding(.bottom, 16)
            }
        }
        .onAppear {
            // The first time the map frames your places (or Naples), never the whole of Italy.
            guard !didFrame else { return }
            didFrame = true
            position = .region(framing(for: pins))
        }
        .onChange(of: showSaved) { _, _ in refit() }
        .onChange(of: showVisited) { _, _ in refit() }
    }

    /// Shown while you have no saved or visited places.
    private var emptyCard: some View {
        HStack(alignment: .top, spacing: 12) {
            PulciMascot(pose: .tip)
                .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 8) {
                Text(String(localized: "Qui compaiono i posti che salvi e quelli che visiti."))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                Button(String(localized: "Inizia da Scopri")) {
                    navigation.openDiscover()
                }
                .font(.subheadline.weight(.semibold))
                .tint(Theme.accent)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .glassSurface(in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
    }

    /// "Vicino a me": asks for the position if needed, shows the nearby places on the map and in a sheet.
    private func startNearby() {
        if !location.isAuthorized && !location.isDenied {
            location.requestPermission()
        }
        location.start()
        if let here = location.lastLocation {
            fillNearby(from: here)
        } else {
            nearbyPlaces = []
        }
        showsNearby = true
    }

    /// Fills the nearby places and zooms the map in on them.
    private func fillNearby(from here: CLLocation) {
        withAnimation { nearbyPlaces = NearbySheet.nearby(store.places, from: here) }
        // The map zooms in on the surroundings, not on all the dots of the region.
        let span = NearbySheet.radius * 2.2
        withAnimation(.easeInOut(duration: 0.5)) {
            position = .region(MKCoordinateRegion(center: here.coordinate, latitudinalMeters: span, longitudinalMeters: span))
        }
    }

    /// After a filter change the map frames the visible places.
    private func refit() {
        withAnimation(.easeInOut(duration: 0.4)) {
            position = .region(framing(for: pins))
        }
    }

    /// Central Naples, from Mergellina to Capodimonte and from the Vomero to the port: the starting frame.
    static let naples = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 40.8455, longitude: 14.2425),
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.065)
    )

    /// Central Naples, where almost all places are: the surroundings and the islands are a pinch away.
    /// Only when you have saved or visited places and none is in the city, those are framed.
    /// The phone's position does not count: someone far away still sees Naples, not the whole of Italy.
    private func framing(for pins: [PlacePin]) -> MKCoordinateRegion {
        guard !pins.isEmpty, pins.allSatisfy({ $0.place.zone.isOutsideCity }) else { return Self.naples }
        let latitudes = pins.map(\.place.latitude), longitudes = pins.map(\.place.longitude)
        let minLat = latitudes.min()!, maxLat = latitudes.max()!
        let minLon = longitudes.min()!, maxLon = longitudes.max()!
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2, longitude: (minLon + maxLon) / 2),
            span: MKCoordinateSpan(
                latitudeDelta: max((maxLat - minLat) * 1.5, 0.025),
                longitudeDelta: max((maxLon - minLon) * 1.5, 0.025)
            )
        )
    }
}

#Preview {
    MapTab()
        .previewEnvironment()
}
