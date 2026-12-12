import SwiftUI
import MapKit

/// La mappa di un itinerario: pallini numerati e percorso (pieno a piedi, a puntini con i mezzi o in auto).
/// Nel foglio si ingrandisce con due dita (un dito fa scorrere il foglio); a tutto schermo si sposta anche
/// con un dito e ha bussola, scala e la tua posizione.
struct ItineraryMap: View {
    let itinerary: Itinerary
    var isFullScreen = false
    /// Le tappe già fatte in "Sto girando": al posto del numero hanno la spunta.
    var doneIDs: Set<String> = []

    @State private var position: MapCameraPosition

    init(itinerary: Itinerary, isFullScreen: Bool = false, doneIDs: Set<String> = []) {
        self.itinerary = itinerary
        self.isFullScreen = isFullScreen
        self.doneIDs = doneIDs
        _position = State(initialValue: .region(Self.framing(itinerary.stops)))
    }

    /// Inquadra le tappe lasciando più spazio in basso: lì stanno il logo di Mappe e "Avvisi legali",
    /// che altrimenti coprono il nome dell'ultima tappa (i nomi stanno sotto i pallini).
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
        // Dei punti di Apple Mappe restano solo le fermate dei mezzi: la mappa è più leggera e le tappe si vedono meglio.
        .mapStyle(.standard(elevation: .flat, pointsOfInterest: .including([.publicTransport])))
        .mapControls {
            if isFullScreen {
                MapUserLocationButton()
                MapCompass()
                MapScaleView()
            }
        }
        // Con i filtri nuovi cambiano le tappe: la mappa le inquadra di nuovo.
        .onChange(of: itinerary.id) { _, _ in
            withAnimation { position = .region(Self.framing(itinerary.stops)) }
        }
        .mapConnectionNotice()
    }
}

/// La mappa dell'itinerario a tutto schermo, da esplorare con le dita.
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
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                        }
                        .tint(.primary)
                        .accessibilityLabel(String(localized: "Chiudi"))
                    }
                }
        }
    }
}
