import Foundation
import CoreLocation
import MapKit

/// La forma di una zona sulla mappa dei Traguardi.
/// Non sono confini ufficiali: Napoli su OpenStreetMap ha solo le municipalità, troppo grandi per le nostre zone.
/// Le forme sono calcolate dai posti della zona (un'area intorno a ciascuno, divisa con le zone vicine
/// e tagliata sulla costa di OpenStreetMap) con `Tools/zone-shapes.py`, e stanno in `zones.json`.
struct ZoneShape: Identifiable {
    let zone: Zone
    /// I pezzi della zona (una zona può averne più d'uno, per esempio due punte di costa).
    let rings: [[CLLocationCoordinate2D]]

    var id: Zone { zone }

    /// Il riquadro che contiene tutta la zona.
    var bounds: (minLatitude: Double, maxLatitude: Double, minLongitude: Double, maxLongitude: Double) {
        let all = rings.flatMap { $0 }
        return (
            all.map(\.latitude).min() ?? 0, all.map(\.latitude).max() ?? 0,
            all.map(\.longitude).min() ?? 0, all.map(\.longitude).max() ?? 0
        )
    }

    /// Il punto cade dentro la zona? (Serve per capire quale zona è stata toccata sulla mappa.)
    func contains(_ point: CLLocationCoordinate2D) -> Bool {
        rings.contains { ring in
            var inside = false
            var j = ring.count - 1
            for i in ring.indices {
                let a = ring[i], b = ring[j]
                if (a.latitude > point.latitude) != (b.latitude > point.latitude),
                   point.longitude < (b.longitude - a.longitude) * (point.latitude - a.latitude) / (b.latitude - a.latitude) + a.longitude {
                    inside.toggle()
                }
                j = i
            }
            return inside
        }
    }

    // MARK: - Dati

    /// Tutte le zone, lette una volta sola da `zones.json`.
    static let all: [ZoneShape] = load()

    static func shape(for zone: Zone) -> ZoneShape? {
        all.first { $0.zone == zone }
    }

    /// La regione che contiene le zone date, con un po' di margine.
    static func region(containing zones: [ZoneShape], padding: Double = 0.18) -> MKCoordinateRegion {
        let boxes = zones.map(\.bounds)
        guard let minLat = boxes.map(\.minLatitude).min(), let maxLat = boxes.map(\.maxLatitude).max(),
              let minLon = boxes.map(\.minLongitude).min(), let maxLon = boxes.map(\.maxLongitude).max() else {
            return MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 40.85, longitude: 14.25), span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08))
        }
        let latSpan = max(maxLat - minLat, 0.01) * (1 + padding * 2)
        let lonSpan = max(maxLon - minLon, 0.01) * (1 + padding * 2)
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2, longitude: (minLon + maxLon) / 2),
            span: MKCoordinateSpan(latitudeDelta: latSpan, longitudeDelta: lonSpan)
        )
    }

    private struct Record: Decodable {
        struct Ring: Decodable {
            let outer: [[Double]]
        }
        let zone: String
        let polygons: [Ring]
    }

    private static func load() -> [ZoneShape] {
        guard let url = Bundle.main.url(forResource: "zones", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let records = try? JSONDecoder().decode([Record].self, from: data) else { return [] }
        return records.compactMap { record in
            guard let zone = Zone(rawValue: record.zone) else { return nil }
            let rings = record.polygons.map { ring in
                ring.outer.compactMap { pair in
                    pair.count == 2 ? CLLocationCoordinate2D(latitude: pair[0], longitude: pair[1]) : nil
                }
            }
            return ZoneShape(zone: zone, rings: rings)
        }
    }
}
