import SwiftUI
import MapKit

/// The full tour: map with the route, stops in order and times between stops
/// (on foot when they are close, otherwise by transport or car, with the route in Apple Maps).
/// With "Filtri" at the top you choose how you move, how far apart the stops are and how much time you have:
/// the tour is rebuilt at once with `replan` (or, when given, with `restart` from the same first stop).
/// With `another` the "Un altro giro" button appears: Pulcì prepares a different tour in place of this one.
struct ItineraryView: View {
    /// Rebuilds the tour with the new filters; `nil` when there is no tour with those filters.
    var replan: ((ItineraryPreferences) -> Itinerary?)?
    /// Rebuilds the tour from its first stop with the new filters.
    var restart: ((Place, ItineraryPreferences) -> Itinerary?)?
    /// A different tour, for "Un altro giro".
    var another: (() -> Itinerary?)?

    @State private var current: Itinerary?
    /// The first stop of the last tour shown: the tour restarts from here when the filters change.
    @State private var start: Place?
    /// The zone of the open tour, for the tour's photos even when the filters find no stops.
    private let zone: Zone

    @StoredItineraryPreferences private var preferences
    @Environment(\.dismiss) private var dismiss
    @State private var detailPlace: Place?
    @State private var showsPicker = false
    @State private var showsFilters = false
    @State private var showsFullMap = false
    @State private var showsTour = false
    @State private var toasts = ToastPresenter()

    init(
        itinerary: Itinerary,
        replan: ((ItineraryPreferences) -> Itinerary?)? = nil,
        restart: ((Place, ItineraryPreferences) -> Itinerary?)? = nil,
        another: (() -> Itinerary?)? = nil
    ) {
        self.replan = replan
        self.restart = restart
        self.another = another
        self.zone = itinerary.zone
        _current = State(initialValue: itinerary)
        _start = State(initialValue: itinerary.stops.first)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                Group {
                    if let current {
                        content(current)
                    } else {
                        noRouteState
                    }
                }
                .padding(.horizontal, Theme.screenMargin)
                .padding(.vertical, 8)
            }
            .background(Theme.background)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    CloseButton { dismiss() }
                }
                if another != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showAnother()
                        } label: {
                            Label(String(localized: "Un altro giro"), systemImage: "shuffle")
                        }
                        .tint(.primary)
                        .accessibilityHint(String(localized: "Pulcì prepara un giro diverso"))
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    ItineraryFiltersButton()
                        .tint(.primary)
                }
            }
            .sheet(item: $detailPlace) { place in
                PlaceDetailSheet(place: place)
            }
            .sheet(isPresented: $showsFilters) {
                ItineraryFiltersView()
            }
            .fullScreenCover(isPresented: $showsFullMap) {
                if let current {
                    ItineraryMapScreen(itinerary: current)
                }
            }
            .fullScreenCover(isPresented: $showsTour) {
                if let current {
                    TourView(itinerary: current)
                }
            }
            .addMemoryFlow(isPresented: $showsPicker, preset: MemoryPreset(subject: .itinerary(current?.zone ?? zone))) { _, count in
                showSaved(count)
            }
            .onChange(of: preferences) { _, newValue in
                if let restart, let start {
                    withAnimation(.easeInOut(duration: 0.25)) { current = restart(start, newValue) }
                } else if let replan {
                    withAnimation(.easeInOut(duration: 0.25)) { current = replan(newValue) }
                }
            }
            .onChange(of: current?.id) { _, _ in
                if let first = current?.stops.first { start = first }
            }
            .toast(toasts)
        }
    }

    /// "Un altro giro": when Pulcì finds one, it takes the place of this one.
    private func showAnother() {
        guard let next = another?() else { return }
        withAnimation(.easeInOut(duration: 0.25)) { current = next }
    }

    // MARK: - Content

    /// Pulcì's title, the map, the stops with the legs between them and the tour's buttons.
    private func content(_ itinerary: Itinerary) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                // Pulcì with the magnifying glass: he looked for the places for you.
                PulciMascot(pose: .search)
                    .frame(width: 64, height: 64)
                    .accessibilityHidden(true)
                Text(itinerary.title)
                    .font(.title2.bold())
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }

            Text(String(localized: "Te lo propone Pulcì: \(itinerary.subtitle), \(itinerary.travelSummary)."))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            map(itinerary)

            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(itinerary.stops.enumerated()), id: \.element.id) { index, place in
                    Button {
                        detailPlace = place
                    } label: {
                        ItineraryStopRow(number: index + 1, place: place)
                    }
                    .buttonStyle(.plain)

                    if index < itinerary.legs.count {
                        legRow(itinerary.legs[index], from: place, to: itinerary.stops[index + 1])
                    }
                }
            }

            // "Sto girando": the tour step by step, with the stops to check, how far the next one is
            // and the quick shot. "Portami lì" for the first stop is there too.
            Button {
                showsTour = true
            } label: {
                Label(String(localized: "Inizia il giro"), systemImage: "figure.walk.motion")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .prominentActionStyle()
            .controlSize(.large)
            .accessibilityHint(String(localized: "Segni le tappe fatte e vedi quanto manca alla prossima"))

            addPhotosButton

            Text(itinerary.hasRides
                 ? String(localized: "I tempi sono stime: tocca un tratto con i mezzi o in auto per vederlo in Apple Mappe.")
                 : String(localized: "I tempi a piedi sono stime: Apple Mappe ti darà il percorso preciso."))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    /// With the chosen filters there is no tour in this zone: say so and propose to change them.
    private var noRouteState: some View {
        VStack(spacing: 14) {
            PulciMascot(pose: .search)
                .frame(width: 120, height: 120)
                .accessibilityHidden(true)
            Text(String(localized: "Nessun giro con questi filtri"))
                .font(.title3.bold())
                .multilineTextAlignment(.center)
            Text(String(localized: "Qui le tappe sono troppo lontane o il tempo non basta. Prova con più tempo, tappe un po' più distanti o con i mezzi."))
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                showsFilters = true
            } label: {
                Label(String(localized: "Cambia i filtri"), systemImage: "slider.horizontal.3")
                    .font(.headline)
                    .padding(.horizontal, 8)
            }
            .prominentActionStyle()
            .controlSize(.large)
            .padding(.top, 6)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 32)
    }

    /// Adds photos to the tour's memories.
    private var addPhotosButton: some View {
        Button {
            showsPicker = true
        } label: {
            Label(String(localized: "Aggiungi foto del giro"), systemImage: "photo.badge.plus")
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .tint(Theme.accent)
    }

    /// "N foto salvate nei Ricordi" after adding the tour's photos.
    private func showSaved(_ count: Int) {
        toasts.show(ToastMessage(
            icon: "checkmark",
            text: count == 1 ? String(localized: "1 foto salvata nei Ricordi") : String(localized: "\(count) foto salvate nei Ricordi")
        ))
    }

    /// The leg to the next stop: on foot just a note, by transport or car a link to Apple Maps.
    @ViewBuilder
    private func legRow(_ leg: ItineraryLeg, from origin: Place, to destination: Place) -> some View {
        switch leg.mode {
        case .walking:
            Label(String(localized: "\(leg.minutes) min a piedi"), systemImage: "figure.walk")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.leading, 40)
                .padding(.vertical, 6)
        case .ride:
            Button {
                MapsLauncher.openRoute(from: origin, to: destination)
            } label: {
                HStack(spacing: 6) {
                    Label(
                        String(localized: "circa \(DateFormatting.duration(leg.minutes)) con i mezzi o in auto · \(DateFormatting.distance(leg.meters))"),
                        systemImage: "car.fill"
                    )
                    Image(systemName: "arrow.up.right")
                        .imageScale(.small)
                        .accessibilityHidden(true)
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(Theme.accent)
                .padding(.leading, 40)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "Da \(origin.title) a \(destination.title): circa \(DateFormatting.duration(leg.minutes)) con i mezzi o in auto"))
            .accessibilityHint(String(localized: "Apre il percorso in Apple Mappe"))
        }
    }

    /// The tour's map: it moves and zooms with the fingers; the button at the top right opens it full screen.
    private func map(_ itinerary: Itinerary) -> some View {
        ItineraryMap(itinerary: itinerary)
            .frame(height: 260)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
            .overlay(alignment: .topTrailing) {
                Button {
                    showsFullMap = true
                } label: {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .frame(width: 44, height: 44)
                        .glassSurface(in: Circle(), interactive: true)
                }
                .buttonStyle(.plain)
                .padding(8)
                .accessibilityLabel(String(localized: "Mappa a tutto schermo"))
            }
    }
}

#Preview {
    let places = PreviewData.store.places.filter { $0.zone == .sanita }
    if let itinerary = ItineraryPlanner.itineraries(for: places).first {
        ItineraryView(itinerary: itinerary)
            .previewEnvironment()
    }
}
