import SwiftUI
import SwiftData

/// "In programma" nell'Elenco, dopo i Salvati (prima era la scheda Calendario): le uscite da oggi in poi, giorno per giorno.
/// I posti hanno l'orario scelto in pervinca (`Theme.accent`), gli eventi a orario fisso in azzurro (`Theme.secondary`).
/// "Aggiungi" sceglie un posto salvato e poi quando andarci; le uscite dei giorni passati restano in fondo, chiuse.
/// Ogni uscita si apre sulla scheda del posto e ha il menu ••• (sposta, a piedi, informazioni, togli).
struct AgendaSection: View {
    /// Chiamata quando un'uscita viene aggiunta o spostata (per il toast).
    var onScheduled: (Date) -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(PlaceStore.self) private var store
    @Environment(EventStore.self) private var eventStore
    @Environment(PhoneCalendar.self) private var phone
    @Query private var saved: [SavedPlace]
    @Query private var scheduledEvents: [ScheduledEvent]

    @State private var sheet: AgendaSheet?
    @State private var showsPast = false
    @State private var showsAllUpcoming = false
    /// Quanti giorni si vedono prima di "Mostra tutte".
    private static let previewDays = 3

    private enum AgendaSheet: Identifiable {
        case add
        case move(SavedPlace, Place)

        var id: String {
            switch self {
            case .add: "add"
            case .move(_, let place): "move-\(place.id)"
            }
        }
    }

    /// Un'uscita: un posto con orario scelto o un evento a orario fisso.
    private struct Entry: Identifiable {
        enum Kind {
            case place(SavedPlace, Place)
            case event(ScheduledEvent, CityEvent)
        }

        let kind: Kind
        let date: Date

        var id: String {
            switch kind {
            case .place(_, let place): "place-\(place.id)"
            case .event(let item, _): "event-\(item.eventID)"
            }
        }

        var color: Color {
            switch kind {
            case .place: Theme.accent
            case .event: Theme.secondary
            }
        }
    }

    private struct Day: Identifiable {
        let date: Date
        let entries: [Entry]
        var id: Date { date }
    }

    // MARK: - Dati

    private var entries: [Entry] {
        let places = saved.compactMap { item -> Entry? in
            guard let date = item.scheduledDate, let place = store.place(id: item.placeID) else { return nil }
            return Entry(kind: .place(item, place), date: date)
        }
        let events = scheduledEvents.compactMap { item -> Entry? in
            guard let event = eventStore.event(id: item.eventID) else { return nil }
            return Entry(kind: .event(item, event), date: event.start)
        }
        return (places + events).sorted { $0.date < $1.date }
    }

    /// Le uscite divise per giorno: da oggi in poi in ordine, quelle passate dalla più recente.
    private var days: (upcoming: [Day], past: [Day]) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let byDay = Dictionary(grouping: entries) { calendar.startOfDay(for: $0.date) }
        let all = byDay.keys.sorted().map { Day(date: $0, entries: byDay[$0] ?? []) }
        return (all.filter { $0.date >= today }, all.filter { $0.date < today }.reversed())
    }

    /// Con i caratteri per l'accessibilità le righe vanno in colonna: ora sopra, testo intero sotto.
    private var isLargeType: Bool { typeSize.isAccessibilitySize }

    private var rowLayout: AnyLayout {
        isLargeType
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(spacing: 12))
    }

    // MARK: - Body

    var body: some View {
        let days = days
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                DetailSectionTitle(text: String(localized: "In programma"))
                Spacer()
                Button {
                    sheet = .add
                } label: {
                    Label(String(localized: "Aggiungi"), systemImage: "plus")
                }
                .font(.subheadline.weight(.semibold))
                .tint(Theme.accent)
                .frame(minHeight: 44)
                .accessibilityLabel(String(localized: "Aggiungi un'uscita"))
            }

            if days.upcoming.isEmpty {
                Text(String(localized: "Niente in programma. Tocca il calendario accanto a un posto salvato, o «Aggiungi», e scegli quando andarci."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                let isLong = days.upcoming.count > Self.previewDays + 1
                let visible = isLong && !showsAllUpcoming ? Array(days.upcoming.prefix(Self.previewDays)) : days.upcoming
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(visible) { day in
                        dayBlock(day)
                    }
                }
                if isLong {
                    let count = days.upcoming.reduce(0) { $0 + $1.entries.count }
                    Button {
                        withAnimation(.snappy(duration: 0.3)) { showsAllUpcoming.toggle() }
                    } label: {
                        Text(showsAllUpcoming ? String(localized: "Mostra meno") : String(localized: "Mostra tutte le \(count) uscite"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }

            if !days.past.isEmpty {
                pastBlock(days.past)
            }
        }
        .sheet(item: $sheet) { content in
            switch content {
            case .add:
                AddToCalendarSheet { date in onScheduled(date) }
            case .move(let item, let place):
                ScheduleSheetView(savedPlace: item, place: place, initialDay: item.scheduledDate) { date in onScheduled(date) }
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(24)
            }
        }
    }

    // MARK: - Giorni

    private func dayBlock(_ day: Day) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(DateFormatting.agendaDay(day.date))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Calendar.current.isDateInToday(day.date) ? Theme.accent : Theme.secondary)
                .padding(.leading, 4)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: 0) {
                ForEach(day.entries) { entry in
                    entryRow(entry)
                    if entry.id != day.entries.last?.id {
                        Divider().padding(.leading, isLargeType ? 0 : 110)
                    }
                }
            }
            .padding(.horizontal, 14)
            .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
        }
    }

    /// Le uscite passate: chiuse, si aprono con un tocco (per rivederle, spostarle o toglierle).
    private func pastBlock(_ past: [Day]) -> some View {
        let count = past.reduce(0) { $0 + $1.entries.count }
        return VStack(alignment: .leading, spacing: 18) {
            Button {
                withAnimation(.snappy(duration: 0.3)) { showsPast.toggle() }
            } label: {
                HStack {
                    Text(String(localized: "Uscite passate"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("\(count)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(showsPast ? 180 : 0))
                }
                .padding(.horizontal, 14)
                .frame(minHeight: 48)
                .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(showsPast ? String(localized: "Aperte") : String(localized: "Chiuse"))
            .accessibilityHint(showsPast ? String(localized: "Nasconde le uscite passate") : String(localized: "Mostra le uscite passate"))

            if showsPast {
                ForEach(past) { day in
                    dayBlock(day)
                }
                .transition(.opacity)
            }
        }
    }

    // MARK: - Righe

    @ViewBuilder
    private func entryRow(_ entry: Entry) -> some View {
        switch entry.kind {
        case .place(let item, let place):
            HStack(spacing: 4) {
                NavigationLink(value: AppRoute.place(id: place.id)) {
                    rowLabel(date: entry.date, color: entry.color, place: place, title: place.title, detail: place.subtitle)
                }
                .buttonStyle(.plain)

                Menu {
                    placeActions(item, place)
                } label: {
                    menuLabel
                }
                .accessibilityLabel(String(localized: "Opzioni per \(place.title)"))
            }
            .contextMenu { placeActions(item, place) }

        case .event(let item, let event):
            let place = event.placeID.flatMap { store.place(id: $0) }
            // Giorno e ora d'inizio sono già scritti: qui l'ora di fine e il posto.
            let until = event.end.flatMap { end in
                Calendar.current.isDate(end, inSameDayAs: event.start) ? String(localized: "Fino alle \(DateFormatting.time(end))") : nil
            }
            let detail = [until, place?.title ?? event.address]
                .compactMap { $0 }
                .joined(separator: " · ")
            HStack(spacing: 4) {
                if let place {
                    NavigationLink(value: AppRoute.place(id: place.id)) {
                        rowLabel(date: entry.date, color: entry.color, place: place, title: event.title, detail: detail)
                    }
                    .buttonStyle(.plain)
                } else {
                    rowLabel(date: entry.date, color: entry.color, place: nil, title: event.title, detail: detail)
                }

                Menu {
                    eventActions(item, event)
                } label: {
                    menuLabel
                }
                .accessibilityLabel(String(localized: "Opzioni per \(event.title)"))
            }
            .contextMenu { eventActions(item, event) }
        }
    }

    private func rowLabel(date: Date, color: Color, place: Place?, title: String, detail: String) -> some View {
        rowLayout {
            Text(DateFormatting.time(date))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .fixedSize()
                .foregroundStyle(color)
                .frame(minWidth: 46, alignment: .leading)
            if !isLargeType, let place {
                PlaceThumbnail(place: place, size: 40)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(isLargeType ? nil : 2)
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(isLargeType ? nil : 2)
            }
            if !isLargeType {
                Spacer(minLength: 0)
            }
        }
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var menuLabel: some View {
        Image(systemName: "ellipsis")
            .font(.subheadline.weight(.bold))
            .foregroundStyle(Theme.secondaryText)
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
    }

    @ViewBuilder
    private func placeActions(_ item: SavedPlace, _ place: Place) -> some View {
        Button(String(localized: "Sposta"), systemImage: "calendar.badge.clock") { sheet = .move(item, place) }
        Button(String(localized: "Portami lì a piedi"), systemImage: "figure.walk") {
            MapsLauncher.openDirections(to: place, mode: .walking)
        }
        Button(String(localized: "Togli dal calendario"), systemImage: "calendar.badge.minus", role: .destructive) {
            withAnimation { CalendarActions.unschedule(item, phone: phone) }
        }
    }

    @ViewBuilder
    private func eventActions(_ item: ScheduledEvent, _ event: CityEvent) -> some View {
        if let url = event.url {
            Button(String(localized: "Informazioni e biglietti"), systemImage: "safari") { openURL(url) }
        }
        Button(String(localized: "Togli dal calendario"), systemImage: "calendar.badge.minus", role: .destructive) {
            withAnimation { CalendarActions.remove(item, context: context, phone: phone) }
        }
    }
}

#Preview {
    NavigationStack {
        ScrollView {
            AgendaSection(onScheduled: { _ in })
                .padding(.horizontal, 16)
        }
        .background(Theme.background)
    }
    .environment(AppNavigation())
    .previewEnvironment()
}
