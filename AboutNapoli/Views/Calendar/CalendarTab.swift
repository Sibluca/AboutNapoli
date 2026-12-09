import SwiftUI
import SwiftData

/// Scheda Calendario: un mese pulito con le tue uscite, l'agenda del giorno scelto,
/// gli eventi a orario fisso e la sincronia con il calendario dell'iPhone.
struct CalendarTab: View {
    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(PlaceStore.self) private var store
    @Environment(EventStore.self) private var eventStore
    @Environment(PhoneCalendar.self) private var phone
    @Environment(AppNavigation.self) private var navigation
    @Query private var saved: [SavedPlace]
    @Query private var scheduledEvents: [ScheduledEvent]

    @Namespace private var zoom
    @State private var month: Date = Calendar.current.dateInterval(of: .month, for: .now)?.start ?? .now
    @State private var selectedDay: Date = Calendar.current.startOfDay(for: .now)
    @State private var sheet: CalendarSheet?
    @State private var toast: ToastMessage?
    @State private var toastTask: Task<Void, Never>?

    private enum CalendarSheet: Identifiable {
        case add(Date)
        case move(SavedPlace, Place)

        var id: String {
            switch self {
            case .add(let day): "add-\(day.timeIntervalSince1970)"
            case .move(_, let place): "move-\(place.id)"
            }
        }
    }

    /// Un'uscita in calendario: un posto con orario scelto o un evento a orario fisso.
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
            case .event: Theme.flame
            }
        }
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

    private var entriesByDay: [Date: [Entry]] {
        Dictionary(grouping: entries) { Calendar.current.startOfDay(for: $0.date) }
    }

    private var markers: [Date: [Color]] {
        entriesByDay.mapValues { $0.map(\.color) }
    }

    private var dayEntries: [Entry] {
        entriesByDay[selectedDay] ?? []
    }

    private var addedEventIDs: Set<String> { Set(scheduledEvents.map(\.eventID)) }

    private var isPastDay: Bool { selectedDay < Calendar.current.startOfDay(for: .now) }

    private var isShowingToday: Bool {
        Calendar.current.isDateInToday(selectedDay)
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
        @Bindable var navigation = navigation
        NavigationStack(path: $navigation.calendarPath) {
            List {
                Section {
                    MonthGrid(month: $month, selectedDay: $selectedDay, markers: markers)
                        .listRowInsets(EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
                }

                agendaSection

                let upcoming = eventStore.upcoming()
                if !upcoming.isEmpty {
                    Section("Eventi in arrivo") {
                        ForEach(upcoming) { event in
                            EventRow(
                                event: event,
                                place: event.placeID.flatMap { store.place(id: $0) },
                                isAdded: addedEventIDs.contains(event.id)
                            ) {
                                Task { await add(event) }
                            }
                        }
                    }
                }

                phoneSection
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Calendario")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !isShowingToday {
                        Button("Oggi") { goToToday() }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        sheet = .add(selectedDay)
                    } label: {
                        Image(systemName: "plus")
                    }
                    .disabled(isPastDay)
                    .accessibilityLabel("Aggiungi un posto a questo giorno")
                }
            }
            .appDestinations(zoom: zoom)
            .sheet(item: $sheet) { content in
                switch content {
                case .add(let day):
                    AddToCalendarSheet(day: day) { date in scheduled(date) }
                case .move(let item, let place):
                    ScheduleSheetView(savedPlace: item, place: place, initialDay: item.scheduledDate) { date in scheduled(date) }
                        .presentationDetents([.large])
                }
            }
            .overlay(alignment: .bottom) {
                if let toast {
                    ToastView(message: toast)
                        .padding(.bottom, 12)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
    }

    // MARK: - Agenda del giorno

    private var agendaSection: some View {
        Section {
            if dayEntries.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text(isPastDay ? "Nessuna uscita in questo giorno." : "Niente in programma.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    if !isPastDay {
                        Button {
                            sheet = .add(selectedDay)
                        } label: {
                            Label("Aggiungi un posto", systemImage: "plus.circle.fill")
                                .font(.subheadline.weight(.semibold))
                        }
                        .buttonStyle(.borderless)
                        .tint(Theme.accent)
                    }
                }
                .padding(.vertical, 6)
            } else {
                ForEach(dayEntries) { entry in
                    entryRow(entry)
                }
            }
        } header: {
            Text(DateFormatting.longDay(selectedDay))
        }
    }

    @ViewBuilder
    private func entryRow(_ entry: Entry) -> some View {
        switch entry.kind {
        case .place(let item, let place):
            NavigationLink(value: AppRoute.place(id: place.id)) {
                rowLayout {
                    TimeBadge(date: entry.date, color: Theme.accent)
                    if !isLargeType {
                        PlaceThumbnail(place: place, size: 40)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(place.title)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(isLargeType ? nil : 2)
                        Text(place.subtitle)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .swipeActions(edge: .trailing) {
                Button("Togli", systemImage: "calendar.badge.minus", role: .destructive) {
                    withAnimation { CalendarActions.unschedule(item, phone: phone) }
                }
                Button("Sposta", systemImage: "calendar.badge.clock") {
                    sheet = .move(item, place)
                }
                .tint(Theme.accent)
            }
            .contextMenu {
                Button("Sposta", systemImage: "calendar.badge.clock") { sheet = .move(item, place) }
                Button("Portami lì a piedi", systemImage: "figure.walk") {
                    MapsLauncher.openDirections(to: place, mode: .walking)
                }
                Button("Togli dal calendario", systemImage: "calendar.badge.minus", role: .destructive) {
                    withAnimation { CalendarActions.unschedule(item, phone: phone) }
                }
            }

        case .event(let item, let event):
            Group {
                if let placeID = event.placeID {
                    NavigationLink(value: AppRoute.place(id: placeID)) {
                        eventLabel(event, date: entry.date)
                    }
                } else {
                    eventLabel(event, date: entry.date)
                }
            }
            .swipeActions(edge: .trailing) {
                Button("Togli", systemImage: "calendar.badge.minus", role: .destructive) {
                    withAnimation { CalendarActions.remove(item, context: context, phone: phone) }
                }
            }
            .contextMenu {
                if let url = event.url {
                    Button("Informazioni e biglietti", systemImage: "safari") { openURL(url) }
                }
                Button("Togli dal calendario", systemImage: "calendar.badge.minus", role: .destructive) {
                    withAnimation { CalendarActions.remove(item, context: context, phone: phone) }
                }
            }
        }
    }

    private func eventLabel(_ event: CityEvent, date: Date) -> some View {
        rowLayout {
            TimeBadge(date: date, color: Theme.flame)
            // Se l'evento è in uno dei nostri posti, la sua foto come piccola icona.
            if !isLargeType, let place = event.placeID.flatMap({ store.place(id: $0) }) {
                PlaceThumbnail(place: place, size: 40)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(event.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(isLargeType ? nil : 2)
                Text([DateFormatting.eventTime(event.start, end: event.end),
                      event.placeID.flatMap { store.place(id: $0)?.title } ?? event.address]
                        .compactMap { $0 }
                        .joined(separator: " · "))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(isLargeType ? nil : 2)
            }
        }
    }

    // MARK: - Calendario dell'iPhone

    private var phoneSection: some View {
        Section {
            Toggle(isOn: Binding(
                get: { phone.isSyncOn },
                set: { newValue in
                    phone.isSyncOn = newValue
                    if newValue { Task { await enableSync() } }
                }
            )) {
                Label("Calendario dell'iPhone", systemImage: "calendar.badge.checkmark")
            }
            .tint(Theme.accent)

            if phone.isSyncOn && phone.needsSettings {
                Button("Apri Impostazioni") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .tint(Theme.accent)
            }
        } footer: {
            Text(phoneFooter)
        }
    }

    private var phoneFooter: String {
        guard phone.isSyncOn else {
            return "Le uscite restano solo nell'app. Quelle già aggiunte all'iPhone restano lì."
        }
        if phone.hasAccess {
            return "Le uscite che aggiungi compaiono anche nel calendario «About Napoli» dell'iPhone e si aggiornano se le sposti o le togli."
        }
        if phone.canAsk {
            return "Alla prima uscita che aggiungi, iOS ti chiederà il permesso di usare il calendario."
        }
        return "Per vedere le uscite sull'iPhone consenti l'accesso completo ai calendari nelle Impostazioni di About Napoli."
    }

    // MARK: - Azioni

    private func goToToday() {
        withAnimation(.snappy) {
            month = Calendar.current.dateInterval(of: .month, for: .now)?.start ?? .now
            selectedDay = Calendar.current.startOfDay(for: .now)
        }
    }

    private func add(_ event: CityEvent) async {
        await CalendarActions.add(event, context: context, places: store, phone: phone)
        withAnimation(.snappy) {
            month = Calendar.current.dateInterval(of: .month, for: event.start)?.start ?? month
            selectedDay = Calendar.current.startOfDay(for: event.start)
        }
        showToast("Aggiunto al calendario · \(DateFormatting.toast(event.start))")
    }

    private func enableSync() async {
        if await phone.prepare() {
            CalendarActions.syncAll(context: context, places: store, events: eventStore, phone: phone)
        }
    }

    private func scheduled(_ date: Date) {
        withAnimation(.snappy) {
            month = Calendar.current.dateInterval(of: .month, for: date)?.start ?? month
            selectedDay = Calendar.current.startOfDay(for: date)
        }
        showToast("Aggiunto al calendario · \(DateFormatting.toast(date))")
    }

    private func showToast(_ text: String) {
        toastTask?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            toast = ToastMessage(icon: "checkmark", text: text)
        }
        toastTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.5))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) { toast = nil }
        }
    }
}

/// L'ora di un'uscita, in una colonna stretta a sinistra.
private struct TimeBadge: View {
    let date: Date
    let color: Color

    var body: some View {
        Text(DateFormatting.time(date))
            .font(.subheadline.weight(.semibold))
            .monospacedDigit()
            .lineLimit(1)
            .fixedSize()
            .foregroundStyle(color)
            .frame(minWidth: 46, alignment: .leading)
    }
}

#Preview {
    CalendarTab()
        .previewEnvironment()
}
