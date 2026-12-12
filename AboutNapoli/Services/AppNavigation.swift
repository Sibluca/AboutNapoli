import SwiftUI
import Observation

/// Le schede della tab bar.
enum AppTab: Hashable {
    /// Discover: Pulcì che chiede il 5.
    case home
    /// Elenco: uscite in programma, giri di Pulcì, salvati, eventi, calendario dell'iPhone.
    case list
    case map, memories
}

/// Le pagine che si aprono dentro una scheda.
enum AppRoute: Hashable {
    /// Scopri, a partire da un posto se indicato (altrimenti dai posti di oggi).
    case discover(startPlaceID: String?)
    /// La scheda di un posto.
    case place(id: String)
    /// Traguardi: serie, badge, posti scoperti.
    case achievements
    /// Le foto di un ricordo: un posto in un giorno, o tutte le foto di un posto.
    case memories(MemoryAlbumKey)
}

/// Da dove parte una transizione "zoom".
enum ZoomSource: Hashable {
    /// La mano di Pulcì in Home: batti il 5 e Scopri si apre da lì.
    case today
    /// La foto di un posto (card di Scopri).
    case place(String)
}

/// Scheda attiva e pagine aperte in ogni scheda. Permette, per esempio, a "Vedi" di un toast
/// di portarti nella scheda Mappa, o a una card di aprire la scheda del posto.
@Observable
final class AppNavigation {
    var tab: AppTab = .home
    var homePath: [AppRoute] = []
    var mapPath: [AppRoute] = []
    var listPath: [AppRoute] = []
    var memoriesPath: [AppRoute] = []

    /// Apre una pagina nella scheda attiva.
    func push(_ route: AppRoute) {
        switch tab {
        case .home: homePath.append(route)
        case .map: mapPath.append(route)
        case .list: listPath.append(route)
        case .memories: memoriesPath.append(route)
        }
    }

    /// Passa a un'altra scheda.
    func show(_ tab: AppTab) {
        self.tab = tab
    }

    /// Apre Scopri da qualunque scheda: si passa alla Home e si apre la pagina degli swipe.
    func openDiscover() {
        homePath = [.discover(startPlaceID: nil)]
        tab = .home
    }
}

// MARK: - Namespace dello zoom

private struct ZoomNamespaceKey: EnvironmentKey {
    static let defaultValue: Namespace.ID? = nil
}

extension EnvironmentValues {
    /// Il namespace delle transizioni "zoom" della scheda in cui ci si trova.
    var zoomNamespace: Namespace.ID? {
        get { self[ZoomNamespaceKey.self] }
        set { self[ZoomNamespaceKey.self] = newValue }
    }
}

extension View {
    /// Registra le pagine dell'app su una pila di navigazione, con le transizioni "zoom".
    func appDestinations(zoom namespace: Namespace.ID) -> some View {
        modifier(AppDestinations(namespace: namespace))
    }

    /// Origine di uno zoom, se la scheda ne ha uno.
    @ViewBuilder
    func zoomSource(_ source: ZoomSource, in namespace: Namespace.ID?) -> some View {
        if let namespace {
            zoomTransitionSource(id: source, in: namespace)
        } else {
            self
        }
    }
}

private struct AppDestinations: ViewModifier {
    let namespace: Namespace.ID
    @Environment(PlaceStore.self) private var store

    func body(content: Content) -> some View {
        content
            .environment(\.zoomNamespace, namespace)
            .navigationDestination(for: AppRoute.self) { route in
                destination(for: route)
                    .environment(\.zoomNamespace, namespace)
            }
    }

    @ViewBuilder
    private func destination(for route: AppRoute) -> some View {
        switch route {
        case .discover(let startPlaceID):
            DiscoverView(startPlaceID: startPlaceID)
                .zoomTransition(sourceID: ZoomSource.today, in: namespace)
        case .place(let id):
            if let place = store.place(id: id) {
                PlaceDetailView(place: place)
                    .zoomTransition(sourceID: ZoomSource.place(id), in: namespace)
            } else {
                ContentUnavailableView(String(localized: "Posto non trovato"), systemImage: "mappin.slash")
            }
        case .achievements:
            AchievementsView()
        case .memories(let key):
            MemoryAlbumView(key: key)
        }
    }
}
