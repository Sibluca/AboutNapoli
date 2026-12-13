import SwiftUI
import MapKit

/// The state of a place on the map: saved (heart), visited (check mark) or near you (pin, from "Vicino a me").
/// Color and symbol together, so they can be told apart without seeing colors.
enum PinState {
    case saved, visited, nearby

    var color: Color {
        switch self {
        case .saved: Theme.accent
        case .visited: Theme.visited
        case .nearby: Theme.secondary
        }
    }

    var symbol: String {
        switch self {
        case .saved: "heart.fill"
        case .visited: "checkmark"
        case .nearby: "mappin"
        }
    }

    /// The state for VoiceOver.
    var label: String {
        switch self {
        case .saved: String(localized: "salvato")
        case .visited: String(localized: "visitato")
        case .nearby: String(localized: "vicino a te")
        }
    }
}

/// A place to put on the map.
struct PlacePin: Identifiable {
    let place: Place
    let state: PinState
    var id: String { place.id }
}

/// The Apple map with a dot for each place. Tapping a dot brings out a callout with the photo;
/// tapping the photo opens the place's detail page.
struct PlacePinMap: View {
    let pins: [PlacePin]
    @Binding var position: MapCameraPosition
    var onOpen: (Place) -> Void

    @State private var selectedID: String?
    /// The current camera, to center the map on the tapped dot without changing the zoom too much.
    @State private var camera: MapCamera?

    /// Beyond this distance (metres) tapping a dot zooms the map in, so crowded dots spread apart.
    private let closeUpDistance: CLLocationDistance = 9_000

    private var selectedPin: PlacePin? {
        guard let selectedID else { return nil }
        return pins.first { $0.id == selectedID }
    }

    var body: some View {
        Map(position: $position) {
            UserAnnotation()

            ForEach(pins) { pin in
                Annotation(pin.place.title, coordinate: pin.place.coordinate, anchor: .center) {
                    Button {
                        select(pin)
                    } label: {
                        PinDot(state: pin.state, size: 24)
                            .scaleEffect(selectedID == pin.id ? 1.25 : 1)
                            .frame(width: 44, height: 44)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(pin.place.title), \(pin.state.label)")
                    .accessibilityHint(selectedID == pin.id ? String(localized: "Nasconde la foto") : String(localized: "Mostra la foto"))
                }
                .annotationTitles(.hidden)
            }

            // The callout comes last, so it sits above the other dots.
            if let pin = selectedPin {
                Annotation(pin.place.title, coordinate: pin.place.coordinate, anchor: .bottom) {
                    PinCallout(pin: pin) { onOpen(pin.place) }
                        .id(pin.id)
                        .padding(.bottom, 20)
                }
                .annotationTitles(.hidden)
            }
        }
        // Of Apple Maps' points only transit stops remain: fewer labels to draw
        // and the dots of your places read better. Flat map, without 3D buildings.
        .mapStyle(.standard(elevation: .flat, pointsOfInterest: .including([.publicTransport])))
        .mapControls {
            MapUserLocationButton()
            MapCompass()
            MapScaleView()
        }
        .onMapCameraChange(frequency: .onEnd) { context in
            camera = context.camera
        }
        .onChange(of: pins.map(\.id)) { _, ids in
            if let selectedID, !ids.contains(selectedID) { self.selectedID = nil }
        }
    }
}

extension PlacePinMap {
    /// Shows (or hides) the place's photo and centers the map on the dot, as Apple Maps does.
    private func select(_ pin: PlacePin) {
        let isClosing = selectedID == pin.id
        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
            selectedID = isClosing ? nil : pin.id
        }
        guard !isClosing else { return }
        let distance = min(camera?.distance ?? closeUpDistance, closeUpDistance)
        withAnimation(.easeInOut(duration: 0.45)) {
            position = .camera(MapCamera(
                centerCoordinate: pin.place.coordinate,
                distance: distance,
                heading: camera?.heading ?? 0,
                pitch: camera?.pitch ?? 0
            ))
        }
    }
}

/// The colored dot with its symbol.
struct PinDot: View {
    let state: PinState
    var size: CGFloat = 24

    var body: some View {
        Circle()
            .fill(state.color)
            .frame(width: size, height: size)
            .overlay {
                Image(systemName: state.symbol)
                    .font(.system(size: size * 0.42, weight: .bold))
                    .foregroundStyle(.white)
            }
            .overlay(Circle().strokeBorder(.white, lineWidth: max(2, size * 0.1)))
            // A thin dark line instead of a shadow: it stands out from the map and costs no extra drawing pass per dot.
            .overlay(Circle().stroke(.black.opacity(0.18), lineWidth: 0.5))
            .accessibilityHidden(true)
    }
}

/// The callout with the photo that comes out of the dot. Tapping it opens the place's detail page.
private struct PinCallout: View {
    let pin: PlacePin
    let onOpen: () -> Void

    @Environment(\.zoomNamespace) private var zoom
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 0) {
            Button(action: onOpen) {
                PlaceArtwork(place: pin.place, iconSize: 40, showsAttribution: false, maxPixel: 400)
                    .frame(width: 132, height: 132)
                    .overlay(alignment: .bottomLeading) {
                        Text(pin.place.title)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                LinearGradient(colors: [.clear, .black.opacity(0.65)], startPoint: .top, endPoint: .bottom)
                            )
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(.white, lineWidth: 3)
                    )
                    .zoomSource(.place(pin.place.id), in: zoom)
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel(String(localized: "Apri \(pin.place.title)"))

            // Tip pointing at the dot.
            Triangle()
                .fill(.white)
                .frame(width: 18, height: 9)
                .offset(y: -1)
        }
        .shadow(color: .black.opacity(0.25), radius: 10, y: 5)
        .scaleEffect(appeared ? 1 : 0.2, anchor: .bottom)
        .opacity(appeared ? 1 : 0)
        .onAppear {
            if reduceMotion {
                appeared = true
            } else {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.7)) { appeared = true }
            }
        }
    }

    /// The callout's tip.
    private struct Triangle: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            path.closeSubpath()
            return path
        }
    }
}

/// A preview with a few saved and visited places.
private struct PlacePinMapPreview: View {
    @State private var position: MapCameraPosition = .automatic

    var body: some View {
        let places = Array(PreviewData.store.places.prefix(8))
        PlacePinMap(
            pins: places.enumerated().map { PlacePin(place: $0.element, state: $0.offset.isMultiple(of: 3) ? .visited : .saved) },
            position: $position
        ) { _ in }
    }
}

#Preview {
    PlacePinMapPreview()
}
