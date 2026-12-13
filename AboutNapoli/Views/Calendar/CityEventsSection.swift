import SwiftUI
import SwiftData

/// "Eventi in arrivo" in Elenco: the events at a fixed day and time (Resources/events.json) not yet
/// scheduled, with "Aggiungi". The added ones are in "In programma"; the section shows only while some are left.
struct CityEventsSection: View {
    /// Called when an event is added (for the toast).
    var onAdded: (Date) -> Void

    @Environment(\.modelContext) private var context
    @Environment(PlaceStore.self) private var store
    @Environment(EventStore.self) private var eventStore
    @Environment(PhoneCalendar.self) private var phone
    @Query private var scheduledEvents: [ScheduledEvent]

    @State private var showsAll = false
    /// How many events are shown before "Mostra tutti".
    private static let previewCount = 3

    var body: some View {
        let added = Set(scheduledEvents.map(\.eventID))
        let upcoming = eventStore.upcoming().filter { !added.contains($0.id) }
        if !upcoming.isEmpty {
            let isLong = upcoming.count > Self.previewCount + 1
            let visible = isLong && !showsAll ? Array(upcoming.prefix(Self.previewCount)) : upcoming
            VStack(alignment: .leading, spacing: 12) {
                DetailSectionTitle(text: String(localized: "Eventi in arrivo"), detail: "\(upcoming.count)")

                VStack(spacing: 0) {
                    ForEach(visible) { event in
                        EventRow(
                            event: event,
                            place: event.placeID.flatMap { store.place(id: $0) }
                        ) {
                            Task { await add(event) }
                        }
                        .padding(.vertical, 8)
                        if event.id != visible.last?.id {
                            Divider()
                        }
                    }
                    if isLong {
                        Divider()
                        ShowMoreButton(isExpanded: showsAll, title: String(localized: "Mostra tutti i \(upcoming.count)")) {
                            showsAll.toggle()
                        }
                    }
                }
                .padding(.horizontal, 14)
                .cardBackground()
            }
        }
    }

    /// Adds the event to the calendars and shows the toast.
    private func add(_ event: CityEvent) async {
        await CalendarActions.add(event, context: context, places: store, phone: phone)
        onAdded(event.start)
    }
}

/// The "Calendario dell'iPhone" switch at the bottom of Elenco: the outings also appear in the iPhone's
/// «About Napoli» calendar. Without permission, "Apri Impostazioni".
struct PhoneCalendarSection: View {
    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Environment(PlaceStore.self) private var store
    @Environment(EventStore.self) private var eventStore
    @Environment(PhoneCalendar.self) private var phone

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(spacing: 0) {
                Toggle(isOn: Binding(
                    get: { phone.isSyncOn },
                    set: { newValue in
                        phone.isSyncOn = newValue
                        if newValue { Task { await enableSync() } }
                    }
                )) {
                    Label(String(localized: "Calendario dell'iPhone"), systemImage: "calendar.badge.checkmark")
                        .font(.body)
                }
                .tint(Theme.accent)
                .frame(minHeight: 52)

                if phone.isSyncOn && phone.needsSettings {
                    Divider()
                    Button(String(localized: "Apri Impostazioni")) {
                        openURL.openSettings()
                    }
                    .tint(Theme.accent)
                    .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                }
            }
            .padding(.horizontal, 14)
            .cardBackground()

            Text(footer)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 14)
        }
    }

    /// What the switch does in the current state.
    private var footer: String {
        guard phone.isSyncOn else {
            return String(localized: "Le uscite restano solo nell'app. Quelle già aggiunte all'iPhone restano lì.")
        }
        if phone.hasAccess {
            return String(localized: "Le uscite che aggiungi compaiono anche nel calendario «About Napoli» dell'iPhone e si aggiornano se le sposti o le togli.")
        }
        if phone.canAsk {
            return String(localized: "Alla prima uscita che aggiungi, iOS ti chiederà il permesso di usare il calendario.")
        }
        return String(localized: "Per vedere le uscite sull'iPhone consenti l'accesso completo ai calendari nelle Impostazioni di About Napoli.")
    }

    /// When syncing is turned on: asks for permission if needed and copies every outing to the iPhone.
    private func enableSync() async {
        if await phone.prepare() {
            CalendarActions.syncAll(context: context, places: store, events: eventStore, phone: phone)
        }
    }
}

#Preview {
    ScrollView {
        VStack(spacing: 30) {
            CityEventsSection(onAdded: { _ in })
            PhoneCalendarSection()
        }
        .padding(.horizontal, 16)
    }
    .background(Theme.background)
    .previewEnvironment()
}

/// "Lingua dell'app" at the bottom of Elenco: opens About Napoli's page in the iPhone's Settings,
/// where Italiano or English is chosen (as for every app). The app also follows the iPhone's language.
struct AppLanguageSection: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                openURL.openSettings()
            } label: {
                HStack(spacing: 12) {
                    Label("Lingua dell'app", systemImage: "globe")
                        .foregroundStyle(.primary)
                    Spacer(minLength: 8)
                    Text(AppLanguage.isEnglish ? "English" : "Italiano")
                        .foregroundStyle(.secondary)
                    Image(systemName: "arrow.up.forward")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .frame(minHeight: 52)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("Apre le Impostazioni di About Napoli, dove puoi scegliere la lingua"))
            .padding(.horizontal, 14)
            .cardBackground()

            Text("Si sceglie in Impostazioni > App > About Napoli > Lingua. La voce compare se sull'iPhone ci sono almeno due lingue (Generali > Lingua e zona); altrimenti l'app segue la lingua dell'iPhone.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 14)
        }
    }
}
