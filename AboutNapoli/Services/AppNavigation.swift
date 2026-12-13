import SwiftUI
import Observation

/// The tabs of the tab bar.
enum AppTab: Hashable {
    /// Discover: Pulcì asking for a high five.
    case home
    /// Elenco: Pulcì's tours, saved places, outings, events, iPhone calendar.
    case list
    case map, memories
}

/// The pages that open inside a tab.
enum AppRoute: Hashable {
    /// Scopri, starting from today's places.
    case discover
    /// A place's detail page.
    case place(id: String)
    /// Achievements: streak, collections, discovered places.
    case achievements
    /// The photos of a memory: one place on one day, or all the photos of a place.
    case memories(MemoryAlbumKey)
}

/// Where a "zoom" transition starts.
enum ZoomSource: Hashable {
    /// Pulcì's hand in Discover: give the high five and Scopri opens from there.
    case today
    /// A place's picture (Scopri card, map callout).
    case place(String)
}

/// The selected tab and the pages open in each tab. Lets, for example, the "Vedi" button of a toast
/// switch tab, or a card open a place's detail page.
@Observable
final class AppNavigation {
    var tab: AppTab = .home
    var homePath: [AppRoute] = []
    var mapPath: [AppRoute] = []
    var listPath: [AppRoute] = []
    var memoriesPath: [AppRoute] = []

    /// Opens a page in the selected tab.
    func push(_ route: AppRoute) {
        switch tab {
        case .home: homePath.append(route)
        case .map: mapPath.append(route)
        case .list: listPath.append(route)
        case .memories: memoriesPath.append(route)
        }
    }

    /// Opens Scopri from any tab: switches to Discover and opens the swipe page.
    func openDiscover() {
        homePath = [.discover]
        tab = .home
    }
}

// MARK: - Zoom namespace

/// The environment key of `zoomNamespace`.
private struct ZoomNamespaceKey: EnvironmentKey {
    static let defaultValue: Namespace.ID? = nil
}

extension EnvironmentValues {
    /// The namespace of the "zoom" transitions of the current tab.
    var zoomNamespace: Namespace.ID? {
        get { self[ZoomNamespaceKey.self] }
        set { self[ZoomNamespaceKey.self] = newValue }
    }
}

extension View {
    /// Registers the app's pages on a navigation stack, with the "zoom" transitions.
    func appDestinations(zoom namespace: Namespace.ID) -> some View {
        modifier(AppDestinations(namespace: namespace))
    }

    /// The source of a zoom, when the tab has a namespace.
    @ViewBuilder
    func zoomSource(_ source: ZoomSource, in namespace: Namespace.ID?) -> some View {
        if let namespace {
            zoomTransitionSource(id: source, in: namespace)
        } else {
            self
        }
    }
}

/// Maps every `AppRoute` to its page.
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

    /// The page of each route.
    @ViewBuilder
    private func destination(for route: AppRoute) -> some View {
        switch route {
        case .discover:
            DiscoverView()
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
