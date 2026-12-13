import SwiftUI
import SwiftData

/// The saved places in the Elenco tab that are not scheduled yet (the outings are in `AgendaSection`).
/// They are grouped by zone or by type (like "Per data | Per posto" in Ricordi): each group is a card
/// with the photos of three places, which opens with a tap. The first group starts open.
/// Each place has the calendar button ("Quando ci vai?") and the ••• menu (story, map, calendar, on foot, remove).
struct SavedListView: View {
    /// Called when a place is put in the calendar (for the toast).
    var onScheduled: (Date) -> Void
    /// Called when a place is removed from the saved ones (for the toast with "Annulla").
    var onRemoved: (CalendarActions.RemovedSaved) -> Void = { _ in }

    /// One sheet at a time.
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
    @AppStorage("savedGrouping") private var grouping: SavedGrouping = .zone

    @State private var sheet: SheetContent?
    /// The open groups (group ids).
    @State private var expanded: Set<String> = []
    /// The groups opened in full: the others show only their first places.
    @State private var showsAll: Set<String> = []
    /// How many places an open group shows before "Mostra tutti".
    private static let previewCount = 4

    /// How the saved places are grouped.
    enum SavedGrouping: String, CaseIterable, Identifiable {
        case zone, category
        var id: String { rawValue }
        var title: String {
            switch self {
            case .zone: String(localized: "Per zona")
            case .category: String(localized: "Per tipo")
            }
        }
    }

    /// A saved place with its data.
    private struct Entry: Identifiable {
        let saved: SavedPlace
        let place: Place
        var id: PersistentIdentifier { saved.id }
    }

    /// A group of saved places: a zone or a type of place.
    private struct SavedGroup: Identifiable {
        let id: String
        let title: String
        let symbol: String?
        let entries: [Entry]

        /// "1 posto", "5 posti"
        var countText: String {
            entries.count == 1 ? String(localized: "1 posto") : String(localized: "\(entries.count) posti")
        }
    }

    private var unscheduled: [SavedPlace] {
        saved.filter { $0.scheduledDate == nil }
    }

    /// The groups in order: the fullest first; on a tie, the city first and then the surroundings, in the zones' order.
    private var groups: [SavedGroup] {
        let entries = unscheduled.compactMap { item in store.place(id: item.placeID).map { Entry(saved: item, place: $0) } }
        let groups: [SavedGroup]
        switch grouping {
        case .zone:
            let byZone = Dictionary(grouping: entries, by: \.place.zone)
            groups = Zone.allCases.compactMap { zone in
                byZone[zone].map { SavedGroup(id: "zone-\(zone.rawValue)", title: zone.name, symbol: nil, entries: $0) }
            }
        case .category:
            let byCategory = Dictionary(grouping: entries, by: \.place.category)
            groups = PlaceCategory.allCases.compactMap { category in
                byCategory[category].map {
                    SavedGroup(id: "category-\(category.rawValue)", title: category.name, symbol: category.symbol, entries: $0)
                }
            }
        }
        // By size, keeping the zones' (or types') own order on a tie.
        return groups.enumerated()
            .sorted { lhs, rhs in
                let (left, right) = (lhs.element.entries.count, rhs.element.entries.count)
                return left != right ? left > right : lhs.offset < rhs.offset
            }
            .map(\.element)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 30) {
            if saved.isEmpty {
                emptyState
            } else {
                savedSection

                if !hasScheduledOnce && !unscheduled.isEmpty {
                    PulciTipView(text: String(localized: "Tocca il calendario accanto a un posto: scegli quando andarci e ti ricordo io di partire. Con ••• leggi la storia e apri la mappa."))
                }
            }
        }
        .sheet(item: $sheet) { content in
            sheetView(for: content)
        }
    }

    // MARK: - Sections

    private var emptyState: some View {
        VStack(spacing: 14) {
            PulciMascot(pose: .tip)
                .frame(width: 96, height: 96)
            Text(String(localized: "Ancora nessun posto salvato"))
                .font(.title3.bold())
            Text(String(localized: "Metti «Mi piace» ai posti in Scopri e li ritrovi qui, pronti da mettere in calendario."))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button(String(localized: "Vai a Scopri")) { navigation.openDiscover() }
                .font(.headline)
                .tint(Theme.accent)
                .frame(minHeight: 44)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
    }

    private var savedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            DetailSectionTitle(text: String(localized: "Salvati"), detail: "\(unscheduled.count)")
            if unscheduled.isEmpty {
                Text(String(localized: "Tutti i tuoi posti salvati sono già in programma."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Picker(String(localized: "Raggruppa"), selection: $grouping) {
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

    /// A group: the photos of three places, the name and how many they are; tapping it opens the rows.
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
                    ThumbnailStack(places: group.entries.prefix(3).map(\.place))
                    VStack(alignment: .leading, spacing: 2) {
                        if let symbol = group.symbol {
                            // The icon in a fixed column keeps the type names aligned.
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
                        Text(group.countText)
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
            .accessibilityLabel("\(group.title), \(group.countText)")
            .accessibilityValue(isOpen ? String(localized: "Aperto") : String(localized: "Chiuso"))
            .accessibilityHint(isOpen ? String(localized: "Nasconde i posti") : String(localized: "Mostra i posti"))
            .accessibilityAddTraits(.isButton)

            if isOpen {
                let isLong = group.entries.count > Self.previewCount + 1
                let showsEverything = !isLong || showsAll.contains(group.id)
                Divider()
                rows(showsEverything ? group.entries : Array(group.entries.prefix(Self.previewCount)))
                    .transition(.opacity)
                if isLong {
                    Divider()
                    ShowMoreButton(isExpanded: showsEverything, title: String(localized: "Mostra tutti i \(group.entries.count)")) {
                        if showsEverything { showsAll.remove(group.id) } else { showsAll.insert(group.id) }
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .cardBackground()
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
    }

    /// The first group stays open when none is: this way the calendar button is visible right away.
    private func openFirstGroupIfNeeded() {
        let ids = groups.map(\.id)
        guard let first = ids.first, !ids.contains(where: expanded.contains) else { return }
        expanded.insert(first)
    }

    /// The rows, separated by thin lines (no card of their own).
    private func rows(_ entries: [Entry]) -> some View {
        VStack(spacing: 0) {
            ForEach(entries) { entry in
                row(entry)
                if entry.id != entries.last?.id {
                    Divider().padding(.leading, 52)
                }
            }
        }
    }

    /// A saved place with its calendar button and ••• menu. Inside a zone group the row shows
    /// the type of place instead of repeating the zone.
    private func row(_ entry: Entry) -> some View {
        let (item, place) = (entry.saved, entry.place)
        return HStack(spacing: 8) {
            NavigationLink(value: AppRoute.place(id: place.id)) {
                PlaceRow(place: place, detail: grouping == .zone ? .categorySubtitle : .subtitle)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            ScheduleButton(placeTitle: place.title) {
                sheet = .schedule(item, place)
            }

            SavedPlaceMenu(
                place: place,
                onHistory: { sheet = .history(place) },
                onDetail: { navigation.push(.place(id: place.id)) },
                onSchedule: { sheet = .schedule(item, place) },
                onRemove: { remove(item) }
            )
        }
    }

    // MARK: - Sheets

    /// "Quando ci vai?" or the story of the place.
    @ViewBuilder
    private func sheetView(for content: SheetContent) -> some View {
        switch content {
        case .schedule(let item, let place):
            ScheduleSheetView(savedPlace: item, place: place) { date in
                hasScheduledOnce = true
                onScheduled(date)
            }
            // Full height: below the time slots there is Pulcì with the alarm clock.
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(24)
        case .history(let place):
            HistorySheetView(place: place) {
                openDetailAfterDismiss(place)
            }
        }
    }

    /// Waits for the story sheet to close before opening the detail page.
    private func openDetailAfterDismiss(_ place: Place) {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            navigation.push(.place(id: place.id))
        }
    }

    // MARK: - Actions

    /// Removes the place from the saved ones and reports it, for the toast with "Annulla".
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

/// The overlapping photos of a few places: the preview of a group of saved places.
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
        // Always the room of three photos, so the group names stay aligned.
        .frame(width: size + 2 * size * 0.58, alignment: .leading)
        .accessibilityHidden(true)
    }
}
