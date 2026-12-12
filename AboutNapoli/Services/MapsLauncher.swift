import Foundation
import MapKit

/// Come vuoi arrivare al posto.
enum TravelMode: String, CaseIterable, Identifiable {
    case driving
    case walking
    case transit

    var id: String { rawValue }

    var title: String {
        switch self {
        case .driving: String(localized: "In auto")
        case .walking: String(localized: "A piedi")
        case .transit: String(localized: "Con i mezzi")
        }
    }

    var symbol: String {
        switch self {
        case .driving: "car.fill"
        case .walking: "figure.walk"
        case .transit: "tram.fill"
        }
    }

    var launchOption: String {
        switch self {
        case .driving: MKLaunchOptionsDirectionsModeDriving
        case .walking: MKLaunchOptionsDirectionsModeWalking
        case .transit: MKLaunchOptionsDirectionsModeTransit
        }
    }
}

/// Collegamento con Apple Mappe.
enum MapsLauncher {
    /// Elemento di Mappe costruito dalle coordinate del posto.
    static func mapItem(for place: Place) -> MKMapItem {
        let item = MKMapItem(placemark: MKPlacemark(coordinate: place.coordinate))
        item.name = place.title
        return item
    }

    /// Cerca il posto in Apple Mappe vicino alle nostre coordinate.
    /// Se lo trova usa la scheda ufficiale (indirizzo, orari, foto), altrimenti le nostre coordinate.
    static func resolve(_ place: Place) async -> MKMapItem {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = place.title
        request.region = MKCoordinateRegion(center: place.coordinate, latitudinalMeters: 3_000, longitudinalMeters: 3_000)
        request.resultTypes = [.pointOfInterest, .address]

        guard let response = try? await MKLocalSearch(request: request).start() else {
            return mapItem(for: place)
        }

        func distance(_ item: MKMapItem) -> CLLocationDistance {
            item.placemark.location?.distance(from: place.location) ?? .greatestFiniteMagnitude
        }

        if let best = response.mapItems.min(by: { distance($0) < distance($1) }), distance(best) < 600 {
            return best
        }
        return mapItem(for: place)
    }

    /// Il risultato di Apple Mappe è davvero il nostro posto? La ricerca prende il risultato più vicino,
    /// che a volte è un altro luogo (un ristorante accanto a un monumento): sito, telefono e scheda
    /// di Apple Mappe si usano solo se il nome ha almeno una parola importante in comune.
    static func isSamePlace(_ item: MKMapItem, as place: Place) -> Bool {
        guard let name = item.name else { return false }
        return !significantWords(name).isDisjoint(with: significantWords(place.title))
    }

    private static let commonWords: Set<String> = [
        "di", "del", "della", "dello", "dei", "degli", "delle", "da", "a", "al", "alla", "e", "il", "lo", "la", "i", "gli", "le",
        "in", "san", "santa", "santo", "sant", "chiesa", "basilica", "museo", "complesso", "monumentale", "parco", "palazzo",
        "villa", "piazza", "via", "castel", "castello", "real", "reale", "napoli", "the", "of", "nazionale", "archeologico"
    ]

    private static func significantWords(_ text: String) -> Set<String> {
        let folded = text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "it_IT"))
        let words = folded.components(separatedBy: CharacterSet.alphanumerics.inverted)
        return Set(words.filter { $0.count > 2 && !commonWords.contains($0) })
    }

    /// Apre Apple Mappe con il percorso verso il posto.
    static func openDirections(to item: MKMapItem, mode: TravelMode) {
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: mode.launchOption])
    }

    /// Apre Apple Mappe con il percorso già pronto nel modo di spostarsi preferito: basta toccare "Vai".
    static func openRoute(to item: MKMapItem) {
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault])
    }

    static func openDirections(to place: Place, mode: TravelMode) {
        openDirections(to: mapItem(for: place), mode: mode)
    }

    /// Apre Apple Mappe con il percorso da una tappa all'altra, nel modo di spostarsi preferito
    /// (per i tratti troppo lunghi da fare a piedi: Mappe propone mezzi o auto).
    static func openRoute(from origin: Place, to destination: Place) {
        MKMapItem.openMaps(
            with: [mapItem(for: origin), mapItem(for: destination)],
            launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault]
        )
    }
}
