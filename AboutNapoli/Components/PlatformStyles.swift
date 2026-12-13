import SwiftUI

/// Native styles of recent iOS versions, with a fallback for iOS 17.
extension View {
    /// Liquid Glass on iOS 26 and later, system material before.
    /// Only for controls that float over content (pictures, maps).
    @ViewBuilder
    func glassSurface<S: Shape>(in shape: S, interactive: Bool = false) -> some View {
        if #available(iOS 26, *) {
            glassEffect(interactive ? .regular.interactive() : .regular, in: shape)
        } else {
            background(.ultraThinMaterial, in: shape)
        }
    }

    /// Where a "zoom" transition starts (iOS 18 and later).
    @ViewBuilder
    func zoomTransitionSource(id: some Hashable, in namespace: Namespace.ID) -> some View {
        if #available(iOS 18, *) {
            matchedTransitionSource(id: id, in: namespace)
        } else {
            self
        }
    }

    /// A page that opens by zooming out of its source (iOS 18 and later).
    @ViewBuilder
    func zoomTransition(sourceID: some Hashable, in namespace: Namespace.ID) -> some View {
        if #available(iOS 18, *) {
            navigationTransition(.zoom(sourceID: sourceID, in: namespace))
        } else {
            self
        }
    }

    /// The main button of a screen: prominent glass on iOS 26, filled before.
    @ViewBuilder
    func prominentActionStyle() -> some View {
        if #available(iOS 26, *) {
            buttonStyle(.glassProminent)
        } else {
            buttonStyle(.borderedProminent)
        }
    }

    /// A soft fade under the top bar when content scrolls beneath it (iOS 26 and later;
    /// before that the system bar already draws its own background).
    @ViewBuilder
    func softTopScrollEdge() -> some View {
        if #available(iOS 26, *) {
            scrollEdgeEffectStyle(.soft, for: .top)
        } else {
            self
        }
    }

    /// Reports whether the page has scrolled past `offset` points (iOS 18 and later), for example
    /// to show the title in the bar once the large one has left the screen.
    @ViewBuilder
    func onScrolledPast(_ offset: CGFloat, perform action: @escaping (Bool) -> Void) -> some View {
        if #available(iOS 18, *) {
            onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top > offset
            } action: { _, isPast in
                action(isPast)
            }
        } else {
            self
        }
    }

    /// Keeps the tab bar visible, even while scrolling.
    @ViewBuilder
    func tabBarAlwaysVisible() -> some View {
        if #available(iOS 26, *) {
            tabBarMinimizeBehavior(.never)
        } else {
            self
        }
    }
}

extension OpenURLAction {
    /// Opens the app's page in the Settings app (permissions and language).
    func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) { self(url) }
    }
}

/// A slight shrink while pressed, for large surfaces that act as buttons.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
