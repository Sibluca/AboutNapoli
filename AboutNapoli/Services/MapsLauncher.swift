import Foundation
import MapKit

/// How you want to get to the place.
enum TravelMode {
    case driving
    case walking
    case transit

    /// SF Symbol of the round button.
    var symbol: String {
        switch self {
        case .driving: "car.fill"
        case .walking: "figure.walk"
        case .transit: "tram.fill"
        }
    }

    /// The matching Apple Maps directions mode.
    var launchOption: String {
        switch self {
        case .driving: MKLaunchOptionsDirectionsModeDriving
        case .walking: MKLaunchOptionsDirectionsModeWalking
        case .transit: MKLaunchOptionsDirectionsModeTransit
        }
    }
}

/// The link with Apple Maps.
enum MapsLauncher {
    /// A Maps item built from the place's coordinates.
    static func mapItem(for place: Place) -> MKMapItem {
        let item = MKMapItem(placemark: MKPlacemark(coordinate: place.coordinate))
        item.name = place.title
        return item
    }

    /// Looks for the place in Apple Maps near our coordinates.
    /// When found it uses the official card (address, hours, photos), otherwise our coordinates.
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

    /// Is the Apple Maps result really our place? The search takes the closest result, which is
    /// sometimes another place (a restaurant next to a monument): website, phone and Apple Maps card
    /// are used only when the names share at least one meaningful word.
    static func isSamePlace(_ item: MKMapItem, as place: Place) -> Bool {
        guard let name = item.name else { return false }
        return !significantWords(name).isDisjoint(with: significantWords(place.title))
    }

    /// Words too common to tell two places apart. Mostly Italian on purpose: the place names are Italian.
    private static let commonWords: Set<String> = [
        "di", "del", "della", "dello", "dei", "degli", "delle", "da", "a", "al", "alla", "e", "il", "lo", "la", "i", "gli", "le",
        "in", "san", "santa", "santo", "sant", "chiesa", "basilica", "museo", "complesso", "monumentale", "parco", "palazzo",
        "villa", "piazza", "via", "castel", "castello", "real", "reale", "napoli", "the", "of", "nazionale", "archeologico"
    ]

    /// The meaningful words of a name, without accents and capitals.
    private static func significantWords(_ text: String) -> Set<String> {
        let folded = text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "it_IT"))
        let words = folded.components(separatedBy: CharacterSet.alphanumerics.inverted)
        return Set(words.filter { $0.count > 2 && !commonWords.contains($0) })
    }

    /// Opens Apple Maps with directions to the place in the given mode.
    static func openDirections(to item: MKMapItem, mode: TravelMode) {
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: mode.launchOption])
    }

    /// Opens Apple Maps with the route ready in the preferred travel mode: just tap "Vai".
    static func openRoute(to item: MKMapItem) {
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault])
    }

    /// Directions to our coordinates, without looking the place up in Apple Maps.
    static func openDirections(to place: Place, mode: TravelMode) {
        openDirections(to: mapItem(for: place), mode: mode)
    }

    /// Opens Apple Maps with the route from one stop to the next, in the preferred travel mode
    /// (for legs too long to walk: Maps proposes transport or car).
    static func openRoute(from origin: Place, to destination: Place) {
        MKMapItem.openMaps(
            with: [mapItem(for: origin), mapItem(for: destination)],
            launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault]
        )
    }
}
