import SwiftUI
import Network

/// Sa se l'iPhone è collegato a Internet. Senza connessione Apple Mappe non scarica la mappa
/// e mostra solo una griglia: le mappe dell'app lo dicono e si ricaricano quando la rete torna.
@Observable
final class NetworkMonitor {
    static let shared = NetworkMonitor()

    private(set) var isOnline = true
    private let monitor = NWPathMonitor()

    private init() {
        monitor.pathUpdateHandler = { [weak self] path in
            let online = path.status == .satisfied
            DispatchQueue.main.async { self?.isOnline = online }
        }
        monitor.start(queue: DispatchQueue(label: "NetworkMonitor", qos: .utility))
    }
}

/// Avviso "Sei offline" sopra una mappa; quando la connessione torna la mappa si ricrea,
/// così riscarica i pezzi che mancavano invece di restare a quadretti.
private struct MapConnectionModifier: ViewModifier {
    let alignment: Alignment
    let padding: EdgeInsets

    @State private var reloadToken = 0
    private var network: NetworkMonitor { .shared }

    func body(content: Content) -> some View {
        content
            .id(reloadToken)
            .overlay(alignment: alignment) {
                if !network.isOnline {
                    Label("Sei offline: la mappa torna quando c'è Internet", systemImage: "wifi.slash")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .glassSurface(in: Capsule())
                        .padding(padding)
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: network.isOnline)
            .onChange(of: network.isOnline) { _, online in
                if online { reloadToken += 1 }
            }
    }
}

extension View {
    /// Per le mappe: avviso quando sei offline e nuovo caricamento quando torna la connessione.
    func mapConnectionNotice(alignment: Alignment = .bottom, padding: EdgeInsets = EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12)) -> some View {
        modifier(MapConnectionModifier(alignment: alignment, padding: padding))
    }
}
