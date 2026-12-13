import SwiftUI
import MapKit

/// A tour's map: numbered dots and route (solid on foot, dotted by transport or car).
/// In the sheet it zooms with two fingers (one finger scrolls the sheet); full screen it also pans
/// with one finger and has compass, scale and your position.
struct ItineraryMap: View {
    let itinerary: Itinerary
    var isFullScreen = false
    /// The stops already done in "Sto girando": they show a check mark instead of the number.
    var doneIDs: Set<String> = []

    @State private var position: MapCameraPosition

    init(itinerary: Itinerary, isFullScreen: Bool = false, doneIDs: Set<String> = []) {
        self.itinerary = itinerary
        self.isFullScreen = isFullScreen
        self.doneIDs = doneIDs
        _position = State(initialValue: .region(Self.framing(itinerary.stops)))
    }

    /// Frames the stops leaving more room at the bottom: the Maps logo and "Legal" sit there
    /// and would otherwise cover the name of the last stop (names sit below the dots).
    static func framing(_ stops: [Place]) -> MKCoordinateRegion {
        let latitudes = stops.map(\.latitude), longitudes = stops.map(\.longitude)
        guard let minLat = latitudes.min(), let maxLat = latitudes.max(),
              let minLon = longitudes.min(), let maxLon = longitudes.max() else {
            return MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 40.85, longitude: 14.25), span: MKCoordinateSpan(latitudeDelta: 0.03, longitudeDelta: 0.03))
        }
        let height = max(maxLat - minLat, 0.003)
        let width = max(maxLon - minLon, 0.003)
        let top = maxLat + height * 0.25
        let bottom = minLat - height * 0.7
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: (top + bottom) / 2, longitude: (minLon + maxLon) / 2),
            span: MKCoordinateSpan(latitudeDelta: top - bottom, longitudeDelta: width * 1.4)
        )
    }

    var body: some View {
        Map(position: $position, interactionModes: isFullScreen ? .all : [.zoom]) {
            ForEach(Array(itinerary.legs.enumerated()), id: \.offset) { index, leg in
                MapPolyline(coordinates: [itinerary.stops[index].coordinate, itinerary.stops[index + 1].coordinate])
                    .stroke(Theme.accent, style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: leg.mode == .ride ? [2, 8] : []))
            }
            ForEach(Array(itinerary.stops.enumerated()), id: \.element.id) { index, place in
                Annotation(place.title, coordinate: place.coordinate) {
                    if doneIDs.contains(place.id) {
                        PinDot(state: .visited, size: 28)
                    } else {
                        NumberPin(number: index + 1)
                    }
                }
            }
            UserAnnotation()
        }
        // Of Apple Maps' points only transit stops remain: a lighter map where the stops stand out.
        .mapStyle(.standard(elevation: .flat, pointsOfInterest: .including([.publicTransport])))
        .mapControls {
            if isFullScreen {
                MapUserLocationButton()
                MapCompass()
                MapScaleView()
            }
        }
        // With new filters the stops change: frame them again.
        .onChange(of: itinerary.id) { _, _ in
            withAnimation { position = .region(Self.framing(itinerary.stops)) }
        }
        .mapConnectionNotice()
    }
}

/// The tour's map full screen, to explore with the fingers.
struct ItineraryMapScreen: View {
    let itinerary: Itinerary

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ItineraryMap(itinerary: itinerary, isFullScreen: true)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(itinerary.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        CloseButton { dismiss() }
                    }
                }
        }
    }
}
