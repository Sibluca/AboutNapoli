import SwiftUI
import MapKit

/// L'itinerario completo: mappa con il percorso, tappe in ordine e tempi tra le tappe
/// (a piedi se sono vicine, altrimenti con i mezzi o in auto, con il percorso in Apple Mappe).
/// Con "Filtri" in alto scegli come ti muovi, quanto distano le tappe e quanto tempo hai:
/// il giro si rifà subito con `replan` (o, se c'è, con `restart` dalla stessa prima tappa).
/// Con `another` compare "Un altro giro": Pulcì ne prepara uno diverso al posto di questo.
struct ItineraryView: View {
    /// Ricalcola il giro con i filtri nuovi; `nil` se con quei filtri non c'è un giro.
    var replan: ((ItineraryPreferences) -> Itinerary?)?
    /// Rifà il giro dalla sua prima tappa con i filtri nuovi.
    var restart: ((Place, ItineraryPreferences) -> Itinerary?)?
    /// Un giro diverso, per "Un altro giro".
    var another: (() -> Itinerary?)?

    @State private var current: Itinerary?
    /// La prima tappa dell'ultimo giro mostrato: da qui riparte il giro se i filtri cambiano.
    @State private var start: Place?
    /// La zona del giro aperto, per le foto del giro anche quando i filtri non trovano tappe.
    private let zone: Zone

    @StoredItineraryPreferences private var preferences
    @Environment(\.dismiss) private var dismiss
    @State private var detailPlace: Place?
    @State private var showsPicker = false
    @State private var showsFilters = false
    @State private var showsFullMap = false
    @State private var showsTour = false
    @State private var savedPhotos: Int?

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
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .tint(.primary)
                    .accessibilityLabel(String(localized: "Chiudi"))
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
                    Button {
                        showsFilters = true
                    } label: {
                        Label(String(localized: "Filtri"), systemImage: "slider.horizontal.3")
                    }
                    .tint(.primary)
                    .accessibilityHint(String(localized: "Come ti muovi, distanza tra le tappe e durata del giro"))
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
            .overlay(alignment: .bottom) {
                if let savedPhotos {
                    ToastView(message: ToastMessage(
                        icon: "checkmark",
                        text: savedPhotos == 1 ? String(localized: "1 foto salvata nei Ricordi") : String(localized: "\(savedPhotos) foto salvate nei Ricordi")
                    ))
                    .padding(.bottom, 12)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
    }

    /// "Un altro giro": se Pulcì ne trova uno, prende il posto di questo.
    private func showAnother() {
        guard let next = another?() else { return }
        withAnimation(.easeInOut(duration: 0.25)) { current = next }
    }

    // MARK: - Contenuto

    private func content(_ itinerary: Itinerary) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                // Pulcì con la lente: ha cercato i posti per te.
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

            // "Sto girando": il giro passo passo, con le tappe da spuntare, quanto manca alla prossima
            // e lo scatto al volo. Lì c'è anche "Portami lì" per la prima tappa.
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

    /// Con i filtri scelti in questa zona non c'è un giro: lo si dice e si propone di cambiarli.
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

    private func showSaved(_ count: Int) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { savedPhotos = count }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.5))
            withAnimation(.easeOut(duration: 0.25)) { savedPhotos = nil }
        }
    }

    /// Il tratto verso la tappa successiva: a piedi solo un'indicazione, con i mezzi o in auto un collegamento ad Apple Mappe.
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

    /// La mappa del giro: si sposta e si ingrandisce con le dita; in alto a destra si apre a tutto schermo.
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
