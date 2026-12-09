import SwiftUI
import SwiftData

/// L'elenco della scheda Mappa: in cima il generatore di giri di Pulcì (a sorpresa o vicino a te,
/// `TourGeneratorSection`), poi posti salvati e uscite in calendario.
/// I salvati sono raggruppati per zona o per tipo (come Ricordi, "Per data | Per posto"): ogni gruppo è un riquadro
/// con le foto di tre posti, che si apre con un tocco. Il primo gruppo è già aperto.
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

        var id: String {
            switch self {
            case .schedule(_, let place): "schedule-\(place.id)"
            case .history(let place): "history-\(place.id)"
            }
        }
    }

    @Environment(\.modelContext) private var context
    @Environment(PlaceStore.self) private var store
    @Environment(AppNavigation.self) private var navigation
    @Environment(PhoneCalendar.self) private var phone
    @Query(sort: \SavedPlace.savedAt, order: .reverse) private var saved: [SavedPlace]
    @AppStorage("hasScheduledOnce") private var hasScheduledOnce = false

    @State private var sheet: SheetContent?
    @AppStorage("savedGrouping") private var grouping: SavedGrouping = .zone
    /// I gruppi aperti (id del gruppo).
    @State private var expanded: Set<String> = []
    /// I gruppi aperti per intero: gli altri mostrano solo i primi posti.
    @State private var showsAll: Set<String> = []
    /// Quanti posti mostra un gruppo aperto prima di "Mostra tutti".
    private static let previewCount = 4

    /// Come si raggruppano i salvati.
    enum SavedGrouping: String, CaseIterable, Identifiable {
        case zone, category
        var id: String { rawValue }
        var title: String {
            switch self {
            case .zone: "Per zona"
            case .category: "Per tipo"
            }
        }
    }

    /// Un gruppo di salvati: una zona o un tipo di posto.
    private struct SavedGroup: Identifiable {
        let id: String
        let title: String
        let symbol: String?
        let items: [(saved: SavedPlace, place: Place)]
    }

    /// I gruppi in ordine: prima i più pieni; a parità, prima la città e poi i dintorni, nell'ordine delle zone.
    private var groups: [SavedGroup] {
        let pairs = unscheduled.compactMap { item in store.place(id: item.placeID).map { (saved: item, place: $0) } }
        switch grouping {
        case .zone:
            let byZone = Dictionary(grouping: pairs, by: { $0.place.zone })
            return Zone.allCases.compactMap { zone in
                byZone[zone].map { SavedGroup(id: "zone-\(zone.rawValue)", title: zone.name, symbol: nil, items: $0) }
            }
            .enumerated()
            .sorted { lhs, rhs in
                let (l, r) = (lhs.element, rhs.element)
                if l.items.count != r.items.count { return l.items.count > r.items.count }
                return lhs.offset < rhs.offset
            }
            .map(\.element)
        case .category:
            let byCategory = Dictionary(grouping: pairs, by: { $0.place.category })
            return PlaceCategory.allCases.compactMap { category in
                byCategory[category].map {
                    SavedGroup(id: "category-\(category.rawValue)", title: category.name, symbol: category.symbol, items: $0)
                }
            }
            .enumerated()
            .sorted { lhs, rhs in
                let (l, r) = (lhs.element, rhs.element)
                if l.items.count != r.items.count { return l.items.count > r.items.count }
                return lhs.offset < rhs.offset
            }
            .map(\.element)
        }
    }

    private var unscheduled: [SavedPlace] {
        saved.filter { $0.scheduledDate == nil }
    }

    private var scheduled: [SavedPlace] {
        saved
            .filter { $0.scheduledDate != nil }
            .sorted { ($0.scheduledDate ?? .distantFuture) < ($1.scheduledDate ?? .distantFuture) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 30) {
            TourGeneratorSection()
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
        .padding(.top, 8)
    }

    private var savedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Salvati", count: unscheduled.count)
            if unscheduled.isEmpty {
                Text("Tutti i tuoi posti salvati sono già in calendario.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Picker("Raggruppa", selection: $grouping) {
                    ForEach(SavedGrouping.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.segmented)

                VStack(spacing: 10) {
                    ForEach(groups) { group in
                        groupCard(group)
                    }
                }
            }
        }
        .onAppear { openFirstGroupIfNeeded() }
        .onChange(of: grouping) { _, _ in openFirstGroupIfNeeded() }
    }

    /// Un gruppo: in alto le foto di tre posti, il nome e quanti sono; toccandolo si aprono le righe.
    private func groupCard(_ group: SavedGroup) -> some View {
        let isOpen = expanded.contains(group.id)
        return VStack(spacing: 0) {
            Button {
                withAnimation(.snappy(duration: 0.3)) {
                    if isOpen {
                        expanded.remove(group.id)
                        showsAll.remove(group.id)
                    } else {
                        expanded.insert(group.id)
                    }
                }
            } label: {
                HStack(spacing: 12) {
                    ThumbnailStack(places: group.items.prefix(3).map(\.place))
                    VStack(alignment: .leading, spacing: 2) {
                        if let symbol = group.symbol {
                            // Icona in una colonna fissa: i nomi dei tipi restano allineati.
                            HStack(spacing: 6) {
                                Image(systemName: symbol)
                                    .frame(width: 24)
                                    .foregroundStyle(.secondary)
                                Text(group.title)
                                    .foregroundStyle(.primary)
                            }
                            .font(.headline)
                        } else {
                            Text(group.title)
                                .font(.headline)
                                .foregroundStyle(.primary)
                        }
                        Text(group.items.count == 1 ? "1 posto" : "\(group.items.count) posti")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.down")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(isOpen ? 180 : 0))
                }
                .padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(group.title), \(group.items.count == 1 ? "1 posto" : "\(group.items.count) posti")")
            .accessibilityValue(isOpen ? "Aperto" : "Chiuso")
            .accessibilityHint(isOpen ? "Nasconde i posti" : "Mostra i posti")
            .accessibilityAddTraits(.isButton)

            if isOpen {
                let all = group.items.map(\.saved)
                let isLong = all.count > Self.previewCount + 1
                let showsEverything = !isLong || showsAll.contains(group.id)
                Divider()
                rowsContent(showsEverything ? all : Array(all.prefix(Self.previewCount)), hidesZone: grouping == .zone)
                    .transition(.opacity)
                if isLong {
                    Divider()
                    Button {
                        withAnimation(.snappy(duration: 0.3)) {
                            if showsEverything { showsAll.remove(group.id) } else { showsAll.insert(group.id) }
                        }
                    } label: {
                        Text(showsEverything ? "Mostra meno" : "Mostra tutti i \(all.count)")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 14)
        .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
    }

    /// Il primo gruppo resta aperto se non ce n'è nessuno aperto: così il pulsante calendario si vede subito.
    private func openFirstGroupIfNeeded() {
        let ids = groups.map(\.id)
        guard let first = ids.first, !ids.contains(where: expanded.contains) else { return }
        expanded.insert(first)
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
        rowsContent(items)
            .padding(.horizontal, 14)
            .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
    }

    /// Le righe, separate da linee sottili (senza riquadro).
    /// `hidesZone`: dentro un gruppo per zona la riga dice il tipo di posto invece di ripetere la zona.
    private func rowsContent(_ items: [SavedPlace], hidesZone: Bool = false) -> some View {
        VStack(spacing: 0) {
            ForEach(items) { item in
                if let place = store.place(id: item.placeID) {
                    row(item: item, place: place, hidesZone: hidesZone)
                    if item.id != items.last?.id {
                        Divider().padding(.leading, 52)
                    }
                }
            }
        }
    }

    private func row(item: SavedPlace, place: Place, hidesZone: Bool = false) -> some View {
        HStack(spacing: 8) {
            NavigationLink(value: AppRoute.place(id: place.id)) {
                PlaceRow(place: place, detail: item.scheduledDate.map { .scheduled($0) } ?? (hidesZone ? .categorySubtitle : .subtitle))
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

/// Le foto di alcuni posti, sovrapposte: l'anteprima di un gruppo di salvati.
private struct ThumbnailStack: View {
    let places: [Place]
    var size: CGFloat = 38

    var body: some View {
        HStack(spacing: -size * 0.42) {
            ForEach(Array(places.enumerated()), id: \.element.id) { index, place in
                PlaceThumbnail(place: place, size: size)
                    .overlay {
                        RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                            .stroke(Theme.raised, lineWidth: 2.5)
                    }
                    .zIndex(Double(places.count - index))
            }
        }
        // Sempre lo spazio di tre foto, così i nomi dei gruppi restano allineati.
        .frame(width: size + 2 * size * 0.58, alignment: .leading)
        .accessibilityHidden(true)
    }
}
