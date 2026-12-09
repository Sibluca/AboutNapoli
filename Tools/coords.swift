import Foundation
import MapKit

// Confronta le coordinate di places.json con quelle che trova Apple Mappe.
// Uso: swift coords.swift places.json uscita.tsv [quanti]
struct Entry: Decodable { let id: String; let title: String; let latitude: Double; let longitude: Double }
let args = CommandLine.arguments
let entries = try JSONDecoder().decode([Entry].self, from: Data(contentsOf: URL(fileURLWithPath: args[1])))
let limit = args.count > 3 ? Int(args[3])! : entries.count
let region = MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 40.85, longitude: 14.22),
                                latitudinalMeters: 50_000, longitudinalMeters: 50_000)
var lines = ["id\ttitle\tfound\tdistance_m\tlat\tlon\told_lat\told_lon"]
for entry in entries.prefix(limit) {
    let request = MKLocalSearch.Request()
    request.naturalLanguageQuery = "\(entry.title), Napoli"
    request.region = region
    request.resultTypes = [.pointOfInterest, .address]
    let old = CLLocation(latitude: entry.latitude, longitude: entry.longitude)
    do {
        let response = try await MKLocalSearch(request: request).start()
        if let item = response.mapItems.first {
            let c = item.placemark.coordinate
            let d = Int(old.distance(from: CLLocation(latitude: c.latitude, longitude: c.longitude)))
            lines.append("\(entry.id)\t\(entry.title)\t\(item.name ?? "?")\t\(d)\t\(c.latitude)\t\(c.longitude)\t\(entry.latitude)\t\(entry.longitude)")
        } else {
            lines.append("\(entry.id)\t\(entry.title)\t(nessun risultato)\t-1\t\t\t\(entry.latitude)\t\(entry.longitude)")
        }
    } catch {
        lines.append("\(entry.id)\t\(entry.title)\t(errore: \(error.localizedDescription))\t-1\t\t\t\(entry.latitude)\t\(entry.longitude)")
    }
    try await Task.sleep(nanoseconds: 1_400_000_000)
}
try lines.joined(separator: "\n").write(to: URL(fileURLWithPath: args[2]), atomically: true, encoding: .utf8)
print("fatto: \(lines.count - 1)")
