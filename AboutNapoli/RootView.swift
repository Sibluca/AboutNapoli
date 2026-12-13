import SwiftUI
import SwiftData

/// The app's four tabs (Discover, Elenco, Mappa, Ricordi), with the tab bar always visible.
/// The calendar lives inside Elenco ("In programma", events, iPhone calendar).
/// This view also listens to the position to mark the visited places.
struct RootView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(PlaceStore.self) private var store
    @Environment(LocationService.self) private var location
    @Environment(EventStore.self) private var eventStore
    @Environment(PhoneCalendar.self) private var phone

    @State private var navigation = AppNavigation()
    @State private var visitToast = ToastPresenter()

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
        .toast(visitToast, edge: .top)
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
        // Permission just granted (here or in Settings): bring over the outings that are only in the app.
        .onChange(of: phone.hasAccess) { _, granted in
            if granted { syncPhoneCalendar() }
        }
        // Siri or Shortcuts ("Dammi un giro vicino a me"): go to Discover, where Pulcì prepares the tour.
        .onChange(of: IntentRouter.shared.request, initial: true) { _, request in
            guard request != nil else { return }
            navigation.homePath.removeAll()
            navigation.tab = .home
        }
        .onChange(of: location.lastLocation) { _, newLocation in
            guard let newLocation else { return }
            let newVisits = VisitTracker.register(newLocation, places: store.places, context: context)
            if let place = newVisits.first {
                visitToast.show(
                    ToastMessage(icon: "checkmark.seal.fill", iconColor: Theme.accent, text: String(localized: "Sei a \(place.title)! Segnato come visitato")),
                    for: .seconds(3.5)
                )
            }
        }
    }

    /// Copies to the iPhone calendar the outings that never got there.
    private func syncPhoneCalendar() {
        CalendarActions.syncAll(context: context, places: store, events: eventStore, phone: phone, onlyMissing: true)
    }
}

#Preview {
    RootView()
        .previewEnvironment()
}
