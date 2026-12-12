import SwiftUI
import SwiftData
import MapKit

/// La cartolina del giro, da condividere alla fine: la mappa di Apple con il percorso e le tappe numerate,
/// le tue foto come polaroid appoggiate sulla mappa, il titolo del giro e la data.
/// Le foto sono solo le tue (mai quelle dei posti, che hanno licenze da citare). La mappa porta il credito
/// di Apple Mappe, come chiede Apple per le immagini delle mappe; senza rete resta il percorso disegnato.
struct PostcardView: View {
    let itinerary: Itinerary

    @Environment(\.dismiss) private var dismiss
    @Query(sort: \PhotoMemory.takenAt) private var memories: [PhotoMemory]

    @State private var rendered: UIImage?

    /// Le foto delle tappe (o del giro) scattate oggi; se oggi non ce ne sono, le più recenti di quelle tappe.
    private var chosen: [PhotoMemory] {
        let stopIDs = Set(itinerary.stops.map(\.id))
        let mine = memories.filter { memory in
            memory.placeID.map(stopIDs.contains) ?? (memory.itineraryZone == itinerary.zone.rawValue)
        }
        let today = mine.filter { Calendar.current.isDateInToday($0.takenAt) }
        return Array((today.isEmpty ? mine.reversed() : today.reversed()).prefix(4))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Group {
                        if let rendered {
                            Image(uiImage: rendered)
                                .resizable()
                                .scaledToFit()
                                .accessibilityLabel(String(localized: "Cartolina del giro: \(itinerary.title)"))
                        } else {
                            ProgressView()
                                .frame(height: 420)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .shadow(color: .black.opacity(0.15), radius: 14, y: 6)

                    if let rendered {
                        ShareLink(
                            item: Image(uiImage: rendered),
                            preview: SharePreview(itinerary.title, image: Image(uiImage: rendered))
                        ) {
                            Label(String(localized: "Condividi la cartolina"), systemImage: "square.and.arrow.up")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                        }
                        .prominentActionStyle()
                        .controlSize(.large)
                    }

                    if chosen.isEmpty {
                        Text(String(localized: "Non hai ancora foto di queste tappe: scattane una con «Scatta al volo» o aggiungile dai Ricordi, e la cartolina le mostrerà."))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
            }
            .background(Theme.background)
            .navigationTitle(String(localized: "La cartolina"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(String(localized: "Chiudi")) { dismiss() }
                }
            }
            .task { await render() }
        }
    }

    private func render() async {
        var photos: [UIImage] = []
        for memory in chosen {
            if let image = await MemoryImages.image(memory.fileName, maxPixel: 900) { photos.append(image) }
        }
        let layout = PostcardLayout(hasPhotos: !photos.isEmpty)
        let map = await PostcardMap.snapshot(of: itinerary.stops, layout: layout)
        let renderer = ImageRenderer(content: PostcardCanvas(itinerary: itinerary, photos: photos, map: map, layout: layout, date: .now))
        renderer.scale = 3
        rendered = renderer.uiImage
    }
}

// MARK: - Misure

/// Le misure della cartolina (360 × 450 punti, salvata a 1080 × 1350, il formato verticale dei social).
/// Con le foto la mappa è più bassa e le polaroid la coprono in basso: il percorso sta nella parte alta.
private struct PostcardLayout {
    let hasPhotos: Bool

    static let canvas = CGSize(width: 360, height: 450)
    static let padding: CGFloat = 18
    var mapSize: CGSize {
        CGSize(width: Self.canvas.width - Self.padding * 2, height: hasPhotos ? 226 : 272)
    }
    /// Quanto le polaroid coprono il fondo della mappa.
    var photoOverlap: CGFloat { hasPhotos ? 52 : 0 }
}

// MARK: - Mappa

/// L'immagine della mappa di Apple con le tappe già proiettate sopra.
private struct PostcardMap {
    let image: UIImage
    /// Dove cade ogni tappa nell'immagine, in punti.
    let points: [CGPoint]

    @MainActor
    static func snapshot(of stops: [Place], layout: PostcardLayout) async -> PostcardMap? {
        guard !stops.isEmpty else { return nil }
        let options = MKMapSnapshotter.Options()
        options.region = region(for: stops, size: layout.mapSize, coveredBottom: layout.photoOverlap)
        options.size = layout.mapSize
        options.traitCollection = UITraitCollection { traits in
            traits.displayScale = 3
            traits.userInterfaceStyle = .light
        }
        options.preferredConfiguration = MKStandardMapConfiguration(elevationStyle: .flat, emphasisStyle: .muted)
        options.pointOfInterestFilter = .excludingAll
        guard let snapshot = try? await MKMapSnapshotter(options: options).start() else { return nil }
        return PostcardMap(image: snapshot.image, points: stops.map { snapshot.point(for: $0.coordinate) })
    }

    /// Le tappe con un po' di margine, più spazio in basso dove arrivano le polaroid,
    /// e la forma giusta per il riquadro (altrimenti la mappa taglierebbe ai lati).
    private static func region(for stops: [Place], size: CGSize, coveredBottom: CGFloat) -> MKCoordinateRegion {
        let latitudes = stops.map(\.latitude), longitudes = stops.map(\.longitude)
        let minLat = latitudes.min()!, maxLat = latitudes.max()!
        let minLon = longitudes.min()!, maxLon = longitudes.max()!
        let height = max(maxLat - minLat, 0.003)
        let width = max(maxLon - minLon, 0.003)
        // Le polaroid coprono `coveredBottom` punti: lì il percorso non deve finire.
        let coveredShare = coveredBottom / size.height
        let top = maxLat + height * 0.3
        let bottom = minLat - height * (0.3 + coveredShare * 2.2)
        var span = MKCoordinateSpan(latitudeDelta: top - bottom, longitudeDelta: width * 1.6)
        let center = CLLocationCoordinate2D(latitude: (top + bottom) / 2, longitude: (minLon + maxLon) / 2)
        let aspect = size.width / size.height
        let scale = cos(center.latitude * .pi / 180)
        if span.longitudeDelta * scale / span.latitudeDelta > aspect {
            span.latitudeDelta = span.longitudeDelta * scale / aspect
        } else {
            span.longitudeDelta = span.latitudeDelta * aspect / scale
        }
        return MKCoordinateRegion(center: center, span: span)
    }
}

// MARK: - Cartolina

private struct PostcardCanvas: View {
    let itinerary: Itinerary
    let photos: [UIImage]
    let map: PostcardMap?
    let layout: PostcardLayout
    let date: Date

    private let paper = Color(hex: 0xFBF5EC)
    private let ink = Color(hex: 0x2A211C)

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            if photos.isEmpty {
                mapPanel
            } else {
                // Le foto come polaroid appoggiate sul fondo della mappa, un po' storte.
                ZStack(alignment: .bottom) {
                    mapPanel
                        .frame(maxHeight: .infinity, alignment: .top)
                    polaroids
                }
                .frame(height: layout.mapSize.height + polaroidHeight - layout.photoOverlap)
            }

            Spacer(minLength: 0)
            footer
        }
        .padding(PostcardLayout.padding)
        .frame(width: PostcardLayout.canvas.width, height: PostcardLayout.canvas.height)
        .background(paper)
        .overlay {
            // Il bordo delle cartoline: una cornice tratteggiata.
            RoundedRectangle(cornerRadius: 4)
                .strokeBorder(Theme.accent.opacity(0.35), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                .padding(7)
        }
        .environment(\.colorScheme, .light)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(String(localized: "Saluti da Napoli"))
                .font(.system(size: 30, weight: .heavy, design: .serif))
                .italic()
                .foregroundStyle(Theme.accent)
            Text(itinerary.title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(ink)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(DateFormatting.longDay(date))
                .font(.system(size: 12))
                .foregroundStyle(ink.opacity(0.6))
        }
    }

    // MARK: Mappa

    private var mapPanel: some View {
        ZStack(alignment: .topLeading) {
            if let map {
                Image(uiImage: map.image)
                    .resizable()
                RouteOverlay(points: map.points)
                // L'immagine di Apple ha già il logo "Mappe" in basso a sinistra; quando le polaroid
                // lo coprono, il credito si ripete in alto a destra.
                if !photos.isEmpty {
                    Label(String(localized: "Mappe"), systemImage: "apple.logo")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(ink.opacity(0.75))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(.white.opacity(0.85), in: Capsule())
                        .padding(6)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                }
            } else {
                // Senza rete niente mappa: resta il percorso disegnato.
                Color.white
                RouteDrawing(itinerary: itinerary)
            }
        }
        .frame(width: layout.mapSize.width, height: layout.mapSize.height)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(.white, lineWidth: 3)
        }
        .shadow(color: .black.opacity(0.12), radius: 3, y: 1)
    }

    // MARK: Polaroid

    private var shownPhotos: [UIImage] { Array(photos.prefix(4)) }

    /// Il lato della foto: più grande se sono poche.
    private var photoSide: CGFloat {
        switch shownPhotos.count {
        case 1: 118
        case 2: 104
        case 3: 90
        default: 74
        }
    }

    private var polaroidHeight: CGFloat { photoSide * 1.28 }

    private static let angles: [Double] = [-6, 4, -3, 6]

    private var polaroids: some View {
        HStack(spacing: shownPhotos.count > 2 ? -8 : 10) {
            ForEach(Array(shownPhotos.enumerated()), id: \.offset) { index, photo in
                Polaroid(image: photo, side: photoSide)
                    .rotationEffect(.degrees(Self.angles[index % Self.angles.count]))
                    // Un po' sfalsate in altezza, come appoggiate a mano.
                    .offset(y: index.isMultiple(of: 2) ? 0 : -6)
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Fondo

    private var footer: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(String(localized: "\(itinerary.stops.count) tappe · \(DateFormatting.duration(itinerary.totalMinutes))"))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(ink)
                Text(itinerary.stops.enumerated().prefix(5).map { "\($0.offset + 1).\u{00A0}\($0.element.title)" }.joined(separator: "  ")
                     + (itinerary.stops.count > 5 ? " …" : ""))
                    .font(.system(size: 9.5))
                    .foregroundStyle(ink.opacity(0.7))
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
            VStack(spacing: 0) {
                PulciMascot(pose: .celebrate)
                    .frame(width: 40, height: 40)
                Text(String(localized: "About Napoli"))
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(ink.opacity(0.7))
            }
        }
    }
}

/// Una foto con la cornice bianca delle polaroid, più alta in basso.
private struct Polaroid: View {
    let image: UIImage
    let side: CGFloat

    var body: some View {
        Color.clear
            .frame(width: side, height: side)
            .overlay {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
            .padding(.horizontal, side * 0.06)
            .padding(.top, side * 0.06)
            .padding(.bottom, side * 0.22)
            .background(.white)
            .shadow(color: .black.opacity(0.28), radius: 4, y: 2)
    }
}

/// Il percorso sopra la mappa: linea nella tinta (pervinca) e tappe numerate, dove sono davvero.
private struct RouteOverlay: View {
    let points: [CGPoint]

    var body: some View {
        Canvas { context, _ in
            guard !points.isEmpty else { return }
            if points.count > 1 {
                var path = Path()
                path.addLines(points)
                context.stroke(path, with: .color(.white.opacity(0.9)), style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
                context.stroke(path, with: .color(Theme.accent), style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
            }
            let radius: CGFloat = 10
            for (index, point) in points.enumerated() {
                let dot = CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
                context.fill(Path(ellipseIn: dot), with: .color(Theme.accent))
                context.stroke(Path(ellipseIn: dot), with: .color(.white), lineWidth: 2)
                context.draw(Text("\(index + 1)").font(.system(size: 10, weight: .bold)).foregroundStyle(.white), at: point)
            }
        }
    }
}

/// Senza mappa (offline): il percorso disegnato su fondo bianco, con le tappe nella loro posizione.
private struct RouteDrawing: View {
    let itinerary: Itinerary

    var body: some View {
        Canvas { context, size in
            let points = projected(in: CGRect(x: 26, y: 26, width: max(size.width - 52, 1), height: max(size.height - 52, 1)))
            guard points.count > 1 else { return }
            var path = Path()
            path.addLines(points)
            context.stroke(path, with: .color(Theme.accent), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            for (index, point) in points.enumerated() {
                let dot = CGRect(x: point.x - 11, y: point.y - 11, width: 22, height: 22)
                context.fill(Path(ellipseIn: dot), with: .color(Theme.accent))
                context.stroke(Path(ellipseIn: dot), with: .color(.white), lineWidth: 2)
                context.draw(Text("\(index + 1)").font(.system(size: 11, weight: .bold)).foregroundStyle(.white), at: point)
            }
        }
    }

    /// Latitudine e longitudine portate nel riquadro, senza deformare le distanze.
    private func projected(in rect: CGRect) -> [CGPoint] {
        let stops = itinerary.stops
        guard let minLat = stops.map(\.latitude).min(), let maxLat = stops.map(\.latitude).max(),
              let minLon = stops.map(\.longitude).min(), let maxLon = stops.map(\.longitude).max() else { return [] }
        let scaleX = cos(((minLat + maxLat) / 2) * .pi / 180)
        let width = max((maxLon - minLon) * scaleX, 0.0005)
        let height = max(maxLat - minLat, 0.0005)
        let factor = min(rect.width / width, rect.height / height)
        let offsetX = rect.minX + (rect.width - width * factor) / 2
        let offsetY = rect.minY + (rect.height - height * factor) / 2
        return stops.map { stop in
            CGPoint(
                x: offsetX + (stop.longitude - minLon) * scaleX * factor,
                y: offsetY + (maxLat - stop.latitude) * factor
            )
        }
    }
}
