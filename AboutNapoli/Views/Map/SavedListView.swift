import SwiftUI
import SwiftData

/// L'elenco della scheda Mappa: itinerari di Pulcì, posti salvati e uscite in calendario.
/// Ogni posto ha il pulsante calendario ("Quando ci vai?") e il menu ••• (storia, mappa, calendario, a piedi, rimuovi).
struct SavedListView: View {
    /// Chiamata quando un posto viene messo in calendario (per il toast).
    var onScheduled: (Date) -> Void
    /// Chiamata quando un posto viene tolto dai salvati (per il toast con "Annulla").
    var onRemoved: (CalendarActions.RemovedSaved) -> Void = { _ in }

    /// Un solo foglio alla volta.
    private enum SheetContent: Identifiable {
        case schedule(SavedPlace, Place)
        case history(Place)
        case itinerary(Itinerary)

        var id: String {
            switch self {
            case .schedule(_, let place): "schedule-\(place.id)"
            case .history(let place): "history-\(place.id)"
            case .itinerary(let itinerary): "itinerary-\(itinerary.id)"
            }
        }
    }

    @Environment(\.modelContext) private var context
    @Environment(PlaceStore.self) private var store
    @Environment(AppNavigation.self) private var navigation
    @Environment(PhoneCalendar.self) private var phone
    @Query(sort: \SavedPlace.savedAt, order: .reverse) private var saved: [SavedPlace]
    @AppStorage("hasScheduledOnce") private var hasScheduledOnce = false
    @StoredItineraryPreferences private var itineraryPreferences

    @State private var sheet: SheetContent?

    private var unscheduled: [SavedPlace] {
        saved.filter { $0.scheduledDate == nil }
    }

    private var scheduled: [SavedPlace] {
        saved
            .filter { $0.scheduledDate != nil }
            .sorted { ($0.scheduledDate ?? .distantFuture) < ($1.scheduledDate ?? .distantFuture) }
    }

    private var savedPlaces: [Place] {
        saved.compactMap { store.place(id: $0.placeID) }
    }

    /// I giri con i tuoi salvati, secondo i filtri scelti.
    private var itineraries: [Itinerary] {
        ItineraryPlanner.itineraries(for: savedPlaces, preferences: itineraryPreferences)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 30) {
            if saved.isEmpty {
                emptyState
            } else {
                // Con almeno due salvati c'è sempre la sezione, anche quando i filtri non trovano giri:
                // così i filtri restano a portata di mano.
                if saved.count >= ItineraryPlanner.minimumStops {
                    itinerariesSection
                }
                savedSection
                calendarSection

                if !hasScheduledOnce && !unscheduled.isEmpty {
                    PulciTipView(text: "Tocca il calendario accanto a un posto: scegli quando andarci e ti ricordo io di partire. Con ••• leggi la storia e apri la mappa.")
                }
            }
        }
        .sheet(item: $sheet) { content in
            sheetView(for: content)
        }
    }

    // MARK: - Sezioni

    private var emptyState: some View {
        VStack(spacing: 14) {
            PulciMascot(pose: .tip)
                .frame(width: 96, height: 96)
            Text("Ancora nessun posto salvato")
                .font(.title3.bold())
            Text("Metti «Mi piace» ai posti in Scopri e li ritrovi qui. Quando ne salvi qualcuno vicino tra loro, Pulcì ti prepara un itinerario.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button("Vai a Scopri") { navigation.show(.home) }
                .font(.headline)
                .tint(Theme.accent)
                .frame(minHeight: 44)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    private var itinerariesSection: some View {
        let itineraries = itineraries
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                DetailSectionTitle(text: "Pulcì ti propone")
                Spacer()
                ItineraryFiltersButton()
                    .font(.subheadline.weight(.semibold))
                    .tint(Theme.accent)
                    .frame(minHeight: 44)
            }
            if itineraries.isEmpty {
                Text("Con questi filtri i tuoi salvati sono troppo lontani tra loro per un giro. Prova con più tempo, tappe un po' più distanti o con i mezzi.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                itineraryRow(itineraries)
            }
        }
    }

    /// Una fila da scorrere: con tanti itinerari i salvati restano subito sotto.
    private func itineraryRow(_ itineraries: [Itinerary]) -> some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: 10) {
                ForEach(itineraries) { itinerary in
                    Button {
                        sheet = .itinerary(itinerary)
                    } label: {
                        ItineraryCard(itinerary: itinerary)
                            .frame(width: itineraries.count == 1 ? nil : 300)
                            .frame(maxHeight: .infinity, alignment: .top)
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
        .fixedSize(horizontal: false, vertical: true)
    }

    private var savedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Salvati", count: unscheduled.count)
            if unscheduled.isEmpty {
                Text("Tutti i tuoi posti salvati sono già in calendario.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                rows(unscheduled)
            }
        }
    }

    private var calendarSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("In calendario", count: scheduled.count)
            if scheduled.isEmpty {
                Text("Nessuna uscita in programma. Tocca il calendario accanto a un posto e scegli quando andarci.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                rows(scheduled)
            }
        }
    }

    private func sectionTitle(_ title: String, count: Int) -> some View {
        HStack(alignment: .firstTextBaseline) {
            DetailSectionTitle(text: title)
            Spacer()
            Text("\(count)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    /// Righe dentro un riquadro bianco, separate da linee sottili.
    private func rows(_ items: [SavedPlace]) -> some View {
        VStack(spacing: 0) {
            ForEach(items) { item in
                if let place = store.place(id: item.placeID) {
                    row(item: item, place: place)
                    if item.id != items.last?.id {
                        Divider().padding(.leading, 52)
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
    }

    private func row(item: SavedPlace, place: Place) -> some View {
        HStack(spacing: 8) {
            NavigationLink(value: AppRoute.place(id: place.id)) {
                PlaceRow(place: place, detail: item.scheduledDate.map { .scheduled($0) } ?? .subtitle)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if item.scheduledDate == nil {
                ScheduleButton(placeTitle: place.title) {
                    sheet = .schedule(item, place)
                }
            }

            SavedPlaceMenu(
                place: place,
                isScheduled: item.scheduledDate != nil,
                onHistory: { sheet = .history(place) },
                onDetail: { navigation.push(.place(id: place.id)) },
                onSchedule: { sheet = .schedule(item, place) },
                onUnschedule: item.scheduledDate == nil ? nil : { unschedule(item) },
                onRemove: { remove(item) }
            )
        }
    }

    // MARK: - Fogli

    @ViewBuilder
    private func sheetView(for content: SheetContent) -> some View {
        switch content {
        case .schedule(let item, let place):
            ScheduleSheetView(savedPlace: item, place: place) { date in
                hasScheduledOnce = true
                onScheduled(date)
            }
            // A tutta altezza, come dal Calendario: sotto gli orari c'è Pulcì con la sveglia.
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(24)
        case .history(let place):
            HistorySheetView(place: place) {
                openDetailAfterDismiss(place)
            }
        case .itinerary(let itinerary):
            // Con i filtri nuovi: il giro dei tuoi salvati nella stessa zona, se c'è.
            ItineraryView(itinerary: itinerary) { preferences in
                ItineraryPlanner.itineraries(for: savedPlaces, preferences: preferences)
                    .first { $0.zone == itinerary.zone }
            }
        }
    }

    /// Aspetta che il foglio della storia si chiuda prima di aprire la scheda.
    private func openDetailAfterDismiss(_ place: Place) {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            navigation.push(.place(id: place.id))
        }
    }

    // MARK: - Azioni

    private func unschedule(_ item: SavedPlace) {
        withAnimation {
            CalendarActions.unschedule(item, phone: phone)
        }
    }

    private func remove(_ item: SavedPlace) {
        var removed: CalendarActions.RemovedSaved?
        withAnimation {
            removed = CalendarActions.removeSaved(item, context: context, phone: phone)
        }
        if let removed { onRemoved(removed) }
    }
}

#Preview {
    NavigationStack {
        ScrollView {
            SavedListView(onScheduled: { _ in })
                .padding(.horizontal, 16)
        }
        .background(Theme.background)
    }
    .previewEnvironment()
}
