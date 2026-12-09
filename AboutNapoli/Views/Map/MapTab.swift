import SwiftUI
import SwiftData
import MapKit
import CoreLocation

/// Scheda Mappa: tutti i posti salvati e visitati sulla mappa di Apple, con un pallino per tipo.
/// In alto la ricerca su tutti i posti e "Vicino a me"; sul lato le icone Salvati e Visitati con il numero.
/// Toccando un pallino esce la foto; toccando la foto si apre la scheda del posto.
/// "Elenco" mostra gli itinerari di Pulcì, i salvati e le uscite in calendario.
struct MapTab: View {
    enum Mode: String, CaseIterable, Identifiable {
        case map = "Mappa"
        case list = "Elenco"

        var id: String { rawValue }
    }

    @Environment(\.modelContext) private var context
    @Environment(AppNavigation.self) private var navigation
    @Environment(PlaceStore.self) private var store
    @Environment(PhoneCalendar.self) private var phone
    @Environment(LocationService.self) private var location
    @Query private var saved: [SavedPlace]
    @Query private var visits: [VisitedPlace]

    @Namespace private var zoom
    @State private var mode: Mode = .map
    @State private var showSaved = true
    @State private var showVisited = true
    /// Si parte sempre da Napoli: i posti e gli eventi dell'app sono tutti nel golfo, non serve vedere l'Italia intera.
    @State private var position: MapCameraPosition = .region(MapTab.naples)
    @State private var didFrame = false
    @State private var toast: ToastMessage?
    @State private var toastTask: Task<Void, Never>?
    @State private var query = ""
    @FocusState private var isSearching: Bool
    /// I posti vicini, mentre "Vicino a me" è attivo.
    @State private var nearbyPlaces: [Place]?
    @State private var showsNearby = false

    // MARK: - Pallini

    private var savedIDs: Set<String> { Set(saved.map(\.placeID)) }
    private var visitedIDs: Set<String> { Set(visits.map(\.placeID)) }

    /// Un pallino per posto: se è anche visitato vince la spunta.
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

    /// I posti vicini che non sono già sulla mappa come salvati o visitati.
    private func nearbyPins(excluding ids: Set<String>) -> [PlacePin] {
        (nearbyPlaces ?? []).filter { !ids.contains($0.id) }.map { PlacePin(place: $0, state: .nearby) }
    }

    private var searchResults: [Place] {
        Array(MapSearchResults.search(query, in: store.places).prefix(30))
    }

    // MARK: - Body

    var body: some View {
        @Bindable var navigation = navigation
        NavigationStack(path: $navigation.mapPath) {
            Group {
                switch mode {
                case .map:
                    mapContent
                case .list:
                    ScrollView {
                        SavedListView(
                            onScheduled: { date in
                                showToast(ToastMessage(icon: "checkmark", text: "Aggiunto al calendario · \(DateFormatting.toast(date))"))
                            },
                            onRemoved: showRemovedToast
                        )
                        .padding(.horizontal, Theme.screenMargin)
                        .padding(.top, 8)
                        .padding(.bottom, 24)
                    }
                    .scrollIndicators(.hidden)
                    .background(Theme.background)
                }
            }
            .navigationTitle("Mappa")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Picker("Vista", selection: $mode) {
                        ForEach(Mode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 220)
                }
            }
            .appDestinations(zoom: zoom)
            .overlay(alignment: .bottom) {
                if let toast {
                    ToastView(message: toast)
                        .padding(.bottom, 12)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
    }

    // MARK: - Mappa

    private var mapContent: some View {
        PlacePinMap(pins: pins, position: $position) { place in
            navigation.push(.place(id: place.id))
        }
        .mapConnectionNotice(alignment: .top, padding: EdgeInsets(top: 12, leading: 76, bottom: 12, trailing: 12))
        .ignoresSafeArea(edges: .bottom)
        // Le icone e i risultati stanno nella parte della mappa sotto la barra di ricerca.
        .overlay(alignment: .topLeading) {
            VStack(spacing: 10) {
                PinFilterButton(state: .saved, title: "Salvati", count: saved.count, isOn: $showSaved)
                PinFilterButton(state: .visited, title: "Visitati", count: visits.count, isOn: $showVisited)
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
                    .accessibilityLabel("Togli i posti vicini dalla mappa")
                }
            }
            .padding(.leading, Theme.screenMargin)
            .padding(.top, 8)
        }
        .overlay(alignment: .top) {
            if isSearching || !query.isEmpty {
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
        }
        // La ricerca riduce lo spazio della mappa in alto: i controlli di sistema stanno sotto la barra.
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
                isLocating: location.lastLocation == nil,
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
            // La posizione arriva dopo il permesso: si calcolano i posti vicini appena c'è.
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
            // La prima volta la mappa inquadra i tuoi posti (o Napoli), mai l'Italia intera.
            guard !didFrame else { return }
            didFrame = true
            position = .region(framing(for: pins))
        }
        .onChange(of: showSaved) { _, _ in refit() }
        .onChange(of: showVisited) { _, _ in refit() }
    }

    private var emptyCard: some View {
        HStack(alignment: .top, spacing: 12) {
            PulciMascot(pose: .tip)
                .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 8) {
                Text("Qui compaiono i posti che salvi e quelli che visiti.")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Inizia da Scopri") {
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

    /// "Vicino a me": chiede la posizione se serve, mostra i posti vicini sulla mappa e in un foglio.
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

    private func fillNearby(from here: CLLocation) {
        withAnimation { nearbyPlaces = NearbySheet.nearby(store.places, from: here) }
        // La mappa si avvicina ai dintorni, non a tutti i pallini della regione.
        let span = NearbySheet.radius * 2.2
        withAnimation(.easeInOut(duration: 0.5)) {
            position = .region(MKCoordinateRegion(center: here.coordinate, latitudinalMeters: span, longitudinalMeters: span))
        }
    }

    /// Dopo un cambio di filtro la mappa inquadra i posti visibili.
    private func refit() {
        withAnimation(.easeInOut(duration: 0.4)) {
            position = .region(framing(for: pins))
        }
    }

    /// Il centro di Napoli, da Mergellina a Capodimonte e dal Vomero al porto: l'inquadratura di partenza.
    static let naples = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 40.8455, longitude: 14.2425),
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.065)
    )

    /// Il centro di Napoli, dove sono quasi tutti i posti: i dintorni e le isole sono a un pizzico di distanza.
    /// Solo se hai posti salvati o visitati e nessuno è in città, si inquadrano quelli.
    /// La posizione del telefono non conta: chi è lontano vede comunque Napoli, non l'Italia intera.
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

    /// "Tolto dai salvati · Annulla": il posto torna con la sua uscita in calendario.
    private func showRemovedToast(_ removed: CalendarActions.RemovedSaved) {
        let text = removed.scheduledDate == nil ? "Tolto dai salvati" : "Tolto dai salvati e dal calendario"
        showToast(ToastMessage(icon: "trash", text: text, undo: {
            withAnimation(.easeOut(duration: 0.2)) { toast = nil }
            Task { @MainActor in
                await CalendarActions.restore(removed, context: context, places: store, phone: phone)
            }
        }))
    }

    private func showToast(_ message: ToastMessage) {
        toastTask?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { toast = message }
        toastTask = Task { @MainActor in
            try? await Task.sleep(for: message.duration)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) { toast = nil }
        }
    }
}

#Preview {
    MapTab()
        .previewEnvironment()
}
