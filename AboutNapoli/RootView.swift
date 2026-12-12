import SwiftUI
import SwiftData

/// Le quattro schede dell'app (Discover, Elenco, Mappa, Ricordi), con la tab bar sempre visibile.
/// Il calendario è dentro l'Elenco ("In programma", eventi, calendario dell'iPhone).
/// Qui si ascolta anche la posizione per segnare i posti visitati.
struct RootView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(PlaceStore.self) private var store
    @Environment(LocationService.self) private var location
    @Environment(EventStore.self) private var eventStore
    @Environment(PhoneCalendar.self) private var phone

    @State private var navigation = AppNavigation()
    @State private var visitToast: ToastMessage?
    @State private var toastTask: Task<Void, Never>?

    var body: some View {
        TabView(selection: $navigation.tab) {
            HomeView()
                .tabItem { Label(String(localized: "Discover"), systemImage: "house") }
                .tag(AppTab.home)

            ListTab()
                .tabItem { Label(String(localized: "Elenco"), systemImage: "list.bullet") }
                .tag(AppTab.list)

            MapTab()
                .tabItem { Label(String(localized: "Mappa"), systemImage: "map") }
                .tag(AppTab.map)

            MemoriesTab()
                .tabItem { Label(String(localized: "Ricordi"), systemImage: "photo.stack") }
                .tag(AppTab.memories)
        }
        .environment(navigation)
        .tabBarAlwaysVisible()
        .tint(Theme.accent)
        .overlay(alignment: .top) {
            if let visitToast {
                ToastView(message: visitToast)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .onAppear {
            location.start()
            syncPhoneCalendar()
            MemoryActions.tidyUp(context: context)
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                location.start()
                phone.refreshStatus()
            case .background: location.stop()
            default: break
            }
        }
        // Permesso appena dato (qui o nelle Impostazioni): recupera le uscite rimaste solo nell'app.
        .onChange(of: phone.hasAccess) { _, granted in
            if granted { syncPhoneCalendar() }
        }
        // Siri o Comandi rapidi ("Dammi un giro vicino a me"): si va alla Home, dove Pulcì prepara il giro.
        .onChange(of: IntentRouter.shared.request, initial: true) { _, request in
            guard request != nil else { return }
            navigation.homePath.removeAll()
            navigation.show(.home)
        }
        .onChange(of: location.lastLocation) { _, newLocation in
            guard let newLocation else { return }
            let newVisits = VisitTracker.register(newLocation, places: store.places, context: context)
            if let place = newVisits.first {
                showToast(ToastMessage(icon: "checkmark.seal.fill", iconColor: Theme.accent, text: String(localized: "Sei a \(place.title)! Segnato come visitato")))
            }
        }
    }

    private func syncPhoneCalendar() {
        CalendarActions.syncAll(context: context, places: store, events: eventStore, phone: phone, onlyMissing: true)
    }

    private func showToast(_ message: ToastMessage) {
        toastTask?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            visitToast = message
        }
        toastTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(3.5))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                visitToast = nil
            }
        }
    }
}

#Preview {
    RootView()
        .previewEnvironment()
}
