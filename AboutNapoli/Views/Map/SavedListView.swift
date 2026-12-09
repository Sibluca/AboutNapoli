import SwiftUI
import SwiftData

/// L'elenco della scheda Mappa: i posti di oggi (toccane uno e Pulcì ti propone un giro da lì),
/// posti salvati e uscite in calendario.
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
        /// Il giro proposto partendo da un posto di oggi.
        case itinerary(Itinerary, start: Place)

        var id: String {
            switch self {
            case .schedule(_, let place): "schedule-\(place.id)"
            case .history(let place): "history-\(place.id)"
            case .itinerary(let itinerary, _): "itinerary-\(itinerary.id)"
            }
        }
    }

    @Environment(\.modelContext) private var context
    @Environment(PlaceStore.self) private var store
    @Environment(AppNavigation.self) private var navigation
    @Environment(PhoneCalendar.self) private var phone
    @Query(sort: \SavedPlace.savedAt, order: .reverse) private var saved: [SavedPlace]
    @Query private var decks: [DailyDeck]
    @Query private var swipes: [SwipeRecord]
    @Query private var visits: [VisitedPlace]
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

    private var today: DailyDeck? {
        let day = Calendar.current.startOfDay(for: .now)
        return decks.first { $0.day == day }
    }

    /// Nella finestra: i posti di oggi ancora da scegliere in Scopri; se sono finiti, tutti e tre.
    private var todayPlaces: [Place] {
        guard let today else { return [] }
        let ids = today.remainingIDs.isEmpty ? today.placeIDs : today.remainingIDs
        return ids.compactMap { store.place(id: $0) }
    }

    /// Quanti posti di oggi restano da scegliere in Scopri. Finiti quelli non compare niente.
    private var todayStatus: String? {
        guard let today, !today.isCompleted else { return nil }
        let remaining = today.remainingIDs.count
        return remaining == 1 ? "Ne resta 1" : "Ne restano \(remaining)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 30) {
            if !todayPlaces.isEmpty {
                todaySection
            }
            if saved.isEmpty {
                emptyState
            } else {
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
        .onAppear {
            // Anche qui, se l'app resta aperta sull'Elenco quando cambia il giorno.
            _ = DailyPlanner.todayDeck(context: context, store: store)
        }
    }

    // MARK: - Sezioni

    private var emptyState: some View {
        VStack(spacing: 14) {
            PulciMascot(pose: .tip)
                .frame(width: 96, height: 96)
            Text("Ancora nessun posto salvato")
                .font(.title3.bold())
            Text("Metti «Mi piace» ai posti in Scopri e li ritrovi qui, pronti da mettere in calendario.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button("Vai a Scopri") { navigation.openDiscover() }
                .font(.headline)
                .tint(Theme.accent)
                .frame(minHeight: 44)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, todayPlaces.isEmpty ? 40 : 0)
    }

    /// I posti di oggi: la finestra che scorre da sola. Toccane uno e Pulcì propone un giro che parte da lì.
    private var todaySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                DetailSectionTitle(text: "I posti di oggi")
                Spacer()
                if let todayStatus {
                    Text(todayStatus)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            if NaplesWeather.shared.isRaining == true {
                rainNote
            }
            PlaceCarousel(places: todayPlaces, height: 300) { place in
                openItinerary(from: place)
            }
        }
    }

    /// Con la pioggia i giri sono fatti di posti al chiuso: lo si dice, con il credito dei dati meteo.
    private var rainNote: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label("Piove a Napoli: i giri passano per musei, chiese, catacombe e posti al coperto", systemImage: "cloud.rain.fill")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text("Meteo di Open-Meteo.com")
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .padding(.leading, 30)
        }
        .accessibilityElement(children: .combine)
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
        case .itinerary(let itinerary, let start):
            // Con i filtri nuovi: di nuovo un giro che parte dallo stesso posto.
            ItineraryView(itinerary: itinerary) { preferences in
                plannedItinerary(from: start, preferences: preferences)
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

    /// Tocchi un posto di oggi: il giro che parte da lì, con i filtri scelti.
    private func openItinerary(from place: Place) {
        guard let itinerary = plannedItinerary(from: place, preferences: itineraryPreferences) else { return }
        sheet = .itinerary(itinerary, start: place)
    }

    private func plannedItinerary(from place: Place, preferences: ItineraryPreferences) -> Itinerary? {
        PulciItineraries.startingAt(place, store: store, saved: saved, swipes: swipes, visits: visits, preferences: preferences)
    }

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
