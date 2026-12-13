import Foundation
import CoreLocation
import MapKit

/// The shape of a zone on the Achievements map.
/// These are not official boundaries: OpenStreetMap only has Naples's municipalities, too large for our zones.
/// The shapes are computed from the zone's places (an area around each, split with the neighbouring zones
/// and cut along the OpenStreetMap coastline) by `Tools/zone-shapes.py`, and live in `zones.json`.
struct ZoneShape: Identifiable {
    let zone: Zone
    /// The pieces of the zone (a zone can have more than one, for example two stretches of coast).
    let rings: [[CLLocationCoordinate2D]]

    var id: Zone { zone }

    /// The box that contains the whole zone.
    var bounds: (minLatitude: Double, maxLatitude: Double, minLongitude: Double, maxLongitude: Double) {
        let all = rings.flatMap { $0 }
        return (
            all.map(\.latitude).min() ?? 0, all.map(\.latitude).max() ?? 0,
            all.map(\.longitude).min() ?? 0, all.map(\.longitude).max() ?? 0
        )
    }

    /// Does the point fall inside the zone? (Used to tell which zone was tapped on the map.)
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

    // MARK: - Data

    /// All the zones, read once from `zones.json`.
    static let all: [ZoneShape] = load()

    /// The shape of one zone.
    static func shape(for zone: Zone) -> ZoneShape? {
        all.first { $0.zone == zone }
    }

    /// The region that contains the given zones, with some margin.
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

    /// One record of `zones.json`: the zone and the outer ring of each of its polygons.
    private struct Record: Decodable {
        struct Ring: Decodable {
            let outer: [[Double]]
        }
        let zone: String
        let polygons: [Ring]
    }

    /// Reads `zones.json` from the bundle; an unreadable file gives no zones.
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
