import SwiftUI
import Network

/// Knows whether the iPhone is online. Without a connection Apple Maps cannot download the map
/// and shows only a grid: the app's maps say so and reload when the network comes back.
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

/// "Sei offline" notice over a map; when the connection comes back the map is rebuilt,
/// so it downloads the missing tiles instead of staying a grid.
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
    /// For maps: a notice while offline and a reload when the connection comes back.
    func mapConnectionNotice(alignment: Alignment = .bottom, padding: EdgeInsets = EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12)) -> some View {
        modifier(MapConnectionModifier(alignment: alignment, padding: padding))
    }
}
