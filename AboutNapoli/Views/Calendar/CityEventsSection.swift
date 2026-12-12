import SwiftUI
import SwiftData

/// "Eventi in arrivo" nell'Elenco: gli appuntamenti a giorno e ora fissi (Resources/events.json) non ancora
/// in programma, con "Aggiungi". Quelli aggiunti stanno in "In programma"; la sezione si vede solo se ne resta qualcuno.
struct CityEventsSection: View {
    /// Chiamata quando un evento viene aggiunto (per il toast).
    var onAdded: (Date) -> Void

    @Environment(\.modelContext) private var context
    @Environment(PlaceStore.self) private var store
    @Environment(EventStore.self) private var eventStore
    @Environment(PhoneCalendar.self) private var phone
    @Query private var scheduledEvents: [ScheduledEvent]

    @State private var showsAll = false
    /// Quanti eventi si vedono prima di "Mostra tutti".
    private static let previewCount = 3

    var body: some View {
        let added = Set(scheduledEvents.map(\.eventID))
        let upcoming = eventStore.upcoming().filter { !added.contains($0.id) }
        if !upcoming.isEmpty {
            let isLong = upcoming.count > Self.previewCount + 1
            let visible = isLong && !showsAll ? Array(upcoming.prefix(Self.previewCount)) : upcoming
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    DetailSectionTitle(text: String(localized: "Eventi in arrivo"))
                    Spacer()
                    Text("\(upcoming.count)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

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
                        Button {
                            withAnimation(.snappy(duration: 0.3)) { showsAll.toggle() }
                        } label: {
                            Text(showsAll ? String(localized: "Mostra meno") : String(localized: "Mostra tutti i \(upcoming.count)"))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.accent)
                                .frame(maxWidth: .infinity, minHeight: 48)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
            }
        }
    }

    private func add(_ event: CityEvent) async {
        await CalendarActions.add(event, context: context, places: store, phone: phone)
        onAdded(event.start)
    }
}

/// L'interruttore "Calendario dell'iPhone" in fondo all'Elenco: le uscite compaiono anche nel calendario
/// «About Napoli» dell'iPhone. Se manca il permesso, "Apri Impostazioni".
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
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                    .tint(Theme.accent)
                    .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                }
            }
            .padding(.horizontal, 14)
            .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))

            Text(footer)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 14)
        }
    }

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

/// "Lingua dell'app" in fondo all'Elenco: apre la pagina di About Napoli nelle Impostazioni dell'iPhone,
/// dove si sceglie Italiano o English (come per tutte le app). L'app segue anche la lingua dell'iPhone.
struct AppLanguageSection: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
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
            .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))

            Text("Si sceglie in Impostazioni > App > About Napoli > Lingua. La voce compare se sull'iPhone ci sono almeno due lingue (Generali > Lingua e zona); altrimenti l'app segue la lingua dell'iPhone.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 14)
        }
    }
}
