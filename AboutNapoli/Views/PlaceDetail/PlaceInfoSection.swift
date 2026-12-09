import SwiftUI
import MapKit

/// "Info utili" nella scheda del posto: orari (con "Aperto ora" / "Oggi chiuso"), ingresso, prenotazione,
/// accessibilità, sito e telefono, e da dove vengono i dati.
/// Quello che non è verificato non si inventa: sito e telefono possono arrivare da Apple Mappe
/// (solo se il risultato è davvero lo stesso posto) e per gli orari c'è la scheda di Apple Mappe.
struct PlaceInfoSection: View {
    let place: Place
    /// Il posto trovato in Apple Mappe, solo se corrisponde davvero (vedi `MapsLauncher.isSamePlace`).
    let appleItem: MKMapItem?

    @State private var appleCardItem: MKMapItem?

    private var info: PlaceInfo? { place.info }
    private var website: URL? {
        if let site = info?.website, let url = URL(string: site) { return url }
        return appleItem?.url
    }
    private var phone: String? { info?.phone ?? appleItem?.phoneNumber }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            DetailSectionTitle(text: "Info utili")

            VStack(spacing: 0) {
                row(symbol: "clock", title: "Orari") { hoursContent }
                if let entry = info?.entry {
                    divider
                    row(symbol: "ticket", title: "Ingresso") {
                        value(entryText(entry), note: info?.price)
                    }
                }
                if let booking = info?.booking {
                    divider
                    row(symbol: "calendar.badge.clock", title: "Prenotazione") {
                        value(bookingText(booking))
                    }
                }
                if let wheelchair = info?.wheelchair {
                    divider
                    row(symbol: "figure.roll", title: "Accessibilità") {
                        value(wheelchairText(wheelchair), note: info?.wheelchairNote)
                    }
                }
                if let website {
                    divider
                    row(symbol: "safari", title: "Sito") {
                        Link(destination: website) {
                            Text(website.host(percentEncoded: false)?.replacingOccurrences(of: "www.", with: "") ?? website.absoluteString)
                                .font(.body)
                                .foregroundStyle(Theme.accent)
                                .lineLimit(1)
                        }
                    }
                }
                if let phone, let url = URL(string: "tel:" + phone.filter { $0.isNumber || $0 == "+" }) {
                    divider
                    row(symbol: "phone", title: "Telefono") {
                        Link(destination: url) {
                            Text(phone)
                                .font(.body)
                                .foregroundStyle(Theme.accent)
                        }
                        .accessibilityHint("Chiama")
                    }
                }
            }
            .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))

            footer
        }
        .appleMapsCard(item: $appleCardItem)
    }

    // MARK: - Orari

    @ViewBuilder
    private var hoursContent: some View {
        if let hours = info?.openingHours {
            VStack(alignment: .leading, spacing: 4) {
                statusLabel(hours.status())
                ForEach(hours.lines, id: \.self) { line in
                    Text(line)
                        .font(.body)
                        .foregroundStyle(.primary)
                }
                if let closed = hours.closedLine {
                    Text(closed)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                note(info?.hoursNote)
            }
        } else if let text = info?.hoursText {
            value(text, note: info?.hoursNote)
        } else {
            VStack(alignment: .leading, spacing: 6) {
                Text("Non li abbiamo ancora verificati.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                note(info?.hoursNote)
                appleMapsButton(title: "Vedi gli orari in Apple Mappe")
            }
        }
    }

    @ViewBuilder
    private func statusLabel(_ status: OpeningHours.Status) -> some View {
        let (text, color): (String, Color) = switch status {
        case .open(let closesAt): ("Aperto ora · chiude alle \(OpeningHours.clock(closesAt))", Theme.visited)
        case .opensLater(let at): ("Chiuso ora · apre alle \(OpeningHours.clock(at))", .secondary)
        case .closedNow: ("Chiuso ora", .secondary)
        case .closedToday: ("Oggi chiuso", Theme.accent)
        }
        Text(text)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(color)
    }

    // MARK: - Testi

    private func entryText(_ entry: PlaceInfo.Entry) -> String {
        switch entry {
        case .gratuito: "Gratuito"
        case .pagamento: "A pagamento"
        case .offerta: "Offerta libera"
        case .esterno: "Non visitabile all'interno"
        case .bigliettoMezzi: "Serve il biglietto dei mezzi pubblici"
        }
    }

    private func bookingText(_ booking: PlaceInfo.Booking) -> String {
        switch booking {
        case .obbligatoria: "Obbligatoria"
        case .consigliata: "Consigliata"
        case .nonServe: "Non serve"
        }
    }

    private func wheelchairText(_ wheelchair: PlaceInfo.Wheelchair) -> String {
        switch wheelchair {
        case .si: "Accessibile in sedia a rotelle"
        case .inParte: "In parte accessibile"
        case .no: "Non accessibile in sedia a rotelle"
        }
    }

    // MARK: - Fonte

    @ViewBuilder
    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            switch info?.source {
            case .ufficiale:
                if let source = info?.sourceURL, let url = URL(string: source) {
                    Link(destination: url) {
                        Label("Dal sito ufficiale, \(info?.checked ?? "dicembre 2026")", systemImage: "checkmark.seal")
                    }
                    .accessibilityHint("Apre la pagina da cui vengono i dati")
                }
            case .osm:
                Label("Da OpenStreetMap (© i suoi contributori), \(info?.checked ?? "dicembre 2026")", systemImage: "map")
            case .luogo, .none:
                EmptyView()
            }
            Text("Orari e prezzi possono cambiare: controlla prima di partire.")
            if info?.openingHours != nil || info?.hoursText != nil {
                appleMapsButton(title: "Orari e contatti in Apple Mappe")
            }
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .tint(Theme.accent)
    }

    /// Apre la scheda del posto di Apple Mappe (dentro l'app da iOS 18), solo se il posto è stato trovato.
    @ViewBuilder
    private func appleMapsButton(title: String) -> some View {
        if let appleItem {
            Button {
                if #available(iOS 18, *) {
                    appleCardItem = appleItem
                } else {
                    appleItem.openInMaps()
                }
            } label: {
                Label(title, systemImage: "arrow.up.forward.app")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
            .tint(Theme.accent)
            .frame(minHeight: 44)
        }
    }

    // MARK: - Righe

    private var divider: some View {
        Divider().padding(.leading, 56)
    }

    private func row(symbol: String, title: String, @ViewBuilder content: () -> some View) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 14) {
            Image(systemName: symbol)
                .font(.body)
                .foregroundStyle(Theme.accent)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                content()
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .accessibilityElement(children: .combine)
    }

    private func value(_ text: String, note: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(text)
                .font(.body)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
            self.note(note)
        }
    }

    @ViewBuilder
    private func note(_ text: String?) -> some View {
        if let text {
            Text(text)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private extension View {
    /// La scheda di Apple Mappe dentro l'app (iOS 18 e successivi).
    @ViewBuilder
    func appleMapsCard(item: Binding<MKMapItem?>) -> some View {
        if #available(iOS 18, *) {
            mapItemDetailSheet(item: item)
        } else {
            self
        }
    }
}
