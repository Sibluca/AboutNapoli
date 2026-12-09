import SwiftUI

/// Stili nativi delle versioni recenti di iOS, con un ripiego per iOS 17.
extension View {
    /// Liquid Glass su iOS 26 e successivi, materiale di sistema prima.
    /// Solo per controlli che galleggiano sopra contenuti (immagini, mappe).
    @ViewBuilder
    func glassSurface<S: Shape>(in shape: S, interactive: Bool = false) -> some View {
        if #available(iOS 26, *) {
            glassEffect(interactive ? .regular.interactive() : .regular, in: shape)
        } else {
            background(.ultraThinMaterial, in: shape)
        }
    }

    /// Punto di partenza della transizione "zoom" (iOS 18 e successivi).
    @ViewBuilder
    func zoomTransitionSource(id: some Hashable, in namespace: Namespace.ID) -> some View {
        if #available(iOS 18, *) {
            matchedTransitionSource(id: id, in: namespace)
        } else {
            self
        }
    }

    /// Pagina che si apre con uno zoom dal suo punto di partenza (iOS 18 e successivi).
    @ViewBuilder
    func zoomTransition(sourceID: some Hashable, in namespace: Namespace.ID) -> some View {
        if #available(iOS 18, *) {
            navigationTransition(.zoom(sourceID: sourceID, in: namespace))
        } else {
            self
        }
    }

    /// Pulsante principale di una schermata: vetro in evidenza su iOS 26, pieno prima.
    @ViewBuilder
    func prominentActionStyle() -> some View {
        if #available(iOS 26, *) {
            buttonStyle(.glassProminent)
        } else {
            buttonStyle(.borderedProminent)
        }
    }

    /// Sfumatura sotto la barra in alto quando il contenuto ci scorre sotto (iOS 26 e successivi;
    /// prima la barra di sistema mette già il suo sfondo).
    @ViewBuilder
    func softTopScrollEdge() -> some View {
        if #available(iOS 26, *) {
            scrollEdgeEffectStyle(.soft, for: .top)
        } else {
            self
        }
    }

    /// Dice se la pagina è stata scorsa oltre `offset` punti (iOS 18 e successivi), per esempio
    /// per mostrare il titolo nella barra quando quello grande esce dallo schermo.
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

    /// La tab bar resta sempre visibile, anche scorrendo.
    @ViewBuilder
    func tabBarAlwaysVisible() -> some View {
        if #available(iOS 26, *) {
            tabBarMinimizeBehavior(.never)
        } else {
            self
        }
    }
}

/// Leggero rimpicciolimento alla pressione, per superfici grandi che fanno da pulsante.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
