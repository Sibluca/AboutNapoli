import SwiftUI
import SwiftData
import CoreLocation
import UIKit

/// In cima all'Elenco: Pulcì prepara giri sempre diversi, a sorpresa o vicino a te, secondo i filtri.
/// Il carosello mostra sei posti di partenza, scelti di nuovo a ogni visita: toccane uno e parte il giro
/// da lì; "Un altro giro" ne prepara uno nuovo (anche dentro il foglio del giro).
struct TourGeneratorSection: View {
    @Environment(PlaceStore.self) private var store
    @Environment(LocationService.self) private var location
    @Environment(\.openURL) private var openURL
    @Query private var saved: [SavedPlace]
    @Query private var swipes: [SwipeRecord]
    @Query private var visits: [VisitedPlace]
    @StoredItineraryPreferences private var preferences
    @AppStorage("tourGeneratorMode") private var mode: PulciItineraries.Mode = .surprise

    /// I posti di partenza mostrati nel carosello.
    @State private var startIDs: [String] = []
    /// Dove eri quando sono stati scelti i posti vicini: si sceglie di nuovo solo se ti sposti.
    @State private var startsLocation: CLLocation?
    /// Le partenze degli ultimi giri, per non riproporle subito.
    @State private var recent: [String] = []
    @State private var itinerary: Itinerary?
    @State private var showsNoTour = false

    /// Oltre questa distanza i posti "vicini" sono comunque lontani: lo si dice.
    private static let farAway: CLLocationDistance = 5_000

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

    // MARK: - Contenuto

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

    /// Vicino a me senza permesso della posizione: si spiega e si chiede.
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
                Button(location.isDenied ? String(localized: "Apri Impostazioni") : String(localized: "Attiva la posizione")) {
                    if location.isDenied {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    } else {
                        location.requestPermission()
                    }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(minHeight: 44)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
    }

    /// Con la pioggia i giri sono fatti di posti al chiuso: lo si dice, con il credito dei dati meteo.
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

    /// Vicino a me ma lontano da Napoli: i posti proposti sono comunque i più vicini, e lo si dice.
    private var distanceNote: String? {
        guard mode == .nearby, let here = location.lastLocation, let first = startPlaces.first else { return nil }
        let meters = first.location.distance(from: here)
        guard meters > Self.farAway else { return nil }
        let kilometers = Int((meters / 1000).rounded())
        return String(localized: "Sei a \(kilometers) km da questi posti: sono i più vicini a te.")
    }

    // MARK: - Azioni

    /// Sceglie di nuovo i posti di partenza: a sorpresa cambiano a ogni visita, vicino a te solo se ti sposti.
    private func refreshStarts() {
        let here = location.lastLocation
        startIDs = PulciItineraries.starts(mode: mode, here: here, context: context, preferences: preferences).map(\.id)
        startsLocation = here
    }

    /// Tocchi un posto del carosello: un giro che parte da lì, ogni volta un po' diverso.
    private func open(from place: Place) {
        guard let next = PulciItineraries.startingAt(place, context: context, preferences: preferences) else {
            showsNoTour = true
            return
        }
        remember(next)
        itinerary = next
    }

    /// Un giro nuovo nel modo scelto, che non riparte da dove sono partiti gli ultimi giri.
    private func nextItinerary() -> Itinerary? {
        let next = PulciItineraries.generate(mode: mode, here: location.lastLocation, avoiding: recent,
                                             context: context, preferences: preferences)
        if let next { remember(next) }
        return next
    }

    private func remember(_ itinerary: Itinerary) {
        guard let first = itinerary.stops.first?.id else { return }
        recent = Array(([first] + recent.filter { $0 != first }).prefix(6))
    }
}
