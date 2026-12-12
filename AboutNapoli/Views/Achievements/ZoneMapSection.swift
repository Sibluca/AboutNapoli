import SwiftUI
import MapKit

/// "La tua Napoli" nei Traguardi: le zone sulla mappa si colorano man mano che visiti i loro posti.
/// Grigie quelle ancora da scoprire, verdi sempre più piene dalla prima visita,
/// piene quando sei "Esploratore" della zona (3 posti). Sopra, i posti visitati.
/// Si tocca una zona (sulla mappa o nelle etichette sotto) per vedere a che punto sei.
struct ZoneMapSection: View {
    let progress: [ZoneProgress]
    let visitedPlaces: [Place]

    @Environment(AppNavigation.self) private var navigation
    @State private var position: MapCameraPosition = .region(Framing.city.region)
    @State private var selected: Zone?
    /// Larghezza / altezza della mappa: le inquadrature si allargano perché tutta la zona resti dentro.
    @State private var aspect: Double = 362.0 / 340.0

    /// Le due inquadrature pronte: la città e tutto il golfo.
    private enum Framing: String, CaseIterable, Identifiable {
        case city = "Napoli"
        case gulf = "Golfo"

        var id: String { rawValue }

        var region: MKCoordinateRegion {
            switch self {
            // Il cuore della città, da Mergellina a Capodimonte e dal Vomero al porto.
            case .city: MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 40.8455, longitude: 14.2425),
                span: MKCoordinateSpan(latitudeDelta: 0.058, longitudeDelta: 0.085)
            )
            case .gulf: ZoneShape.region(containing: ZoneShape.all, padding: 0.04)
            }
        }
    }

    /// Un pezzo di zona da disegnare (una zona può averne più d'uno).
    private struct Piece: Identifiable {
        let id: String
        let zone: Zone
        let coordinates: [CLLocationCoordinate2D]
    }

    private static let pieces: [Piece] = ZoneShape.all.flatMap { shape in
        shape.rings.enumerated().map { index, ring in
            Piece(id: "\(shape.zone.rawValue)-\(index)", zone: shape.zone, coordinates: ring)
        }
    }

    private var started: Int { progress.filter(\.isStarted).count }

    private func progress(for zone: Zone) -> ZoneProgress? {
        progress.first { $0.zone == zone }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                DetailSectionTitle(text: String(localized: "La tua Napoli"))
                Spacer()
                Text(started == 1 ? String(localized: "1 zona su \(progress.count)") : String(localized: "\(started) zone su \(progress.count)"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            map
                .overlay(alignment: .topTrailing) { framingButtons.padding(10) }

            zoneCard
            zoneChips

            // Le forme non sono confini ufficiali: lo diciamo, insieme al credito della costa.
            Text(String(localized: "Zone disegnate intorno ai posti dell'app · coste © OpenStreetMap"))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Mappa

    private var map: some View {
        MapReader { proxy in
            Map(position: $position, interactionModes: [.zoom]) {
                ForEach(Self.pieces) { piece in
                    let zoneProgress = progress(for: piece.zone)
                    let isSelected = piece.zone == selected
                    MapPolygon(coordinates: piece.coordinates)
                        .foregroundStyle(fill(for: zoneProgress))
                        .stroke(
                            stroke(for: zoneProgress, selected: isSelected),
                            style: StrokeStyle(lineWidth: isSelected ? 3 : 1.5, lineJoin: .round)
                        )
                }

                ForEach(visitedPlaces) { place in
                    Annotation(place.title, coordinate: place.coordinate, anchor: .center) {
                        Button {
                            navigation.push(.place(id: place.id))
                        } label: {
                            PinDot(state: .visited, size: 20)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(place.title)
                    }
                    .annotationTitles(.hidden)
                }
            }
            .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
            .onTapGesture { point in
                guard let coordinate = proxy.convert(point, from: .local) else { return }
                let zone = ZoneShape.all.first { $0.contains(coordinate) }?.zone
                withAnimation(.snappy) { selected = zone == selected ? nil : zone }
            }
        }
        .mapConnectionNotice()
        .frame(height: 340)
        .onGeometryChange(for: Double.self) { proxy in
            proxy.size.height > 0 ? proxy.size.width / proxy.size.height : 1
        } action: { aspect = $0 }
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(localized: "Mappa delle zone: \(started) su \(progress.count) iniziate. Le zone sono elencate qui sotto."))
    }

    /// Le zone da scoprire sono tessere grigie divise da un filo bianco, come un mosaico da colorare.
    private func fill(for zoneProgress: ZoneProgress?) -> Color {
        guard let zoneProgress, zoneProgress.isStarted else { return Self.undiscoveredFill }
        return Theme.visited.opacity(0.22 + 0.43 * zoneProgress.level)
    }

    private func stroke(for zoneProgress: ZoneProgress?, selected: Bool) -> Color {
        if selected { return Color.primary }
        guard let zoneProgress, zoneProgress.isStarted else { return Self.undiscoveredStroke }
        return Theme.visited
    }

    private static let undiscoveredFill = Color(light: 0x8E8E93, dark: 0x8E8E93).opacity(0.22)
    private static let undiscoveredStroke = Color(light: 0xFFFFFF, dark: 0x1C1C1E).opacity(0.9)

    /// "Napoli" e "Golfo": spostano la mappa, anche se l'hai già scelta prima.
    private var framingButtons: some View {
        HStack(spacing: 6) {
            ForEach(Framing.allCases) { framing in
                Button(String(localized: String.LocalizationValue(framing.rawValue))) {
                    withAnimation(.easeInOut(duration: 0.5)) {
                        position = .region(fitted(framing.region))
                    }
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.primary)
                .padding(.horizontal, 12)
                .frame(minHeight: 32)
                .glassSurface(in: Capsule())
                .contentShape(Capsule())
                .accessibilityHint(String(localized: "Inquadra \(framing == .city ? String(localized: "la città") : String(localized: "tutto il golfo"))"))
            }
        }
    }

    // MARK: - Zona scelta

    @ViewBuilder
    private var zoneCard: some View {
        Group {
            if let selected, let zoneProgress = progress(for: selected) {
                HStack(alignment: .center, spacing: 14) {
                    ZoneRing(progress: zoneProgress, size: 48)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(selected.name)
                            .font(.headline)
                        Text(zoneProgress.visited == 1
                             ? String(localized: "1 posto visitato su \(zoneProgress.total)")
                             : String(localized: "\(zoneProgress.visited) posti visitati su \(zoneProgress.total)"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if zoneProgress.isExplored {
                            Label(String(localized: "Esploratore \(selected.ofPhrase)"), systemImage: "checkmark.seal.fill")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Theme.visited)
                        } else {
                            let missing = zoneProgress.goal - zoneProgress.visited
                            Text(missing == 1
                                 ? String(localized: "Ancora 1 visita per diventare Esploratore \(selected.ofPhrase)")
                                 : String(localized: "Ancora \(missing) visite per diventare Esploratore \(selected.ofPhrase)"))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer(minLength: 0)
                }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Text(String(localized: "Ogni posto che visiti colora la sua zona. Con 3 posti diventi Esploratore della zona."))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 16) {
                        legendItem(String(localized: "Da scoprire"), fill: Self.undiscoveredFill, stroke: Color.gray.opacity(0.35))
                        legendItem(String(localized: "Iniziata"), fill: Theme.visited.opacity(0.3), stroke: Theme.visited)
                        legendItem(String(localized: "Esplorata"), fill: Theme.visited.opacity(0.65), stroke: Theme.visited)
                    }
                    .font(.footnote)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
    }

    private func legendItem(_ title: String, fill: Color, stroke: Color) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(fill)
                .overlay {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .strokeBorder(stroke, lineWidth: 1.2)
                }
                .frame(width: 16, height: 16)
            Text(title)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Etichette delle zone

    /// Tutte le zone in fila: toccandone una la mappa ci va e mostra a che punto sei.
    private var zoneChips: some View {
        ScrollViewReader { reader in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(progress) { zoneProgress in
                        ZoneChip(progress: zoneProgress, isSelected: zoneProgress.zone == selected) {
                            select(zoneProgress.zone)
                        }
                        .id(zoneProgress.zone)
                    }
                }
                .padding(.horizontal, 1)
                .padding(.vertical, 2)
            }
            .scrollIndicators(.hidden)
            .onChange(of: selected) { _, zone in
                guard let zone else { return }
                withAnimation(.snappy) { reader.scrollTo(zone, anchor: .center) }
            }
        }
    }

    /// Allarga la regione nel verso che serve perché entri tutta nella mappa (MapKit altrimenti la taglia ai lati).
    private func fitted(_ region: MKCoordinateRegion) -> MKCoordinateRegion {
        let longitudeScale = cos(region.center.latitude * .pi / 180)
        let width = region.span.longitudeDelta * longitudeScale
        let height = region.span.latitudeDelta
        var span = region.span
        if width / height > aspect {
            span.latitudeDelta = width / aspect
        } else {
            span.longitudeDelta = height * aspect / longitudeScale
        }
        return MKCoordinateRegion(center: region.center, span: span)
    }

    private func select(_ zone: Zone) {
        let isSame = selected == zone
        withAnimation(.snappy) { selected = isSame ? nil : zone }
        guard !isSame, let shape = ZoneShape.shape(for: zone) else { return }
        withAnimation(.easeInOut(duration: 0.5)) {
            position = .region(fitted(ZoneShape.region(containing: [shape], padding: 0.35)))
        }
    }
}

/// Il cerchio della zona: si riempie con le visite fino a "Esploratore".
private struct ZoneRing: View {
    let progress: ZoneProgress
    var size: CGFloat = 48

    var body: some View {
        ZStack {
            Circle().fill(progress.isExplored ? Theme.visited : Theme.surface)
            if !progress.isExplored {
                Circle()
                    .trim(from: 0, to: progress.level)
                    .stroke(Theme.visited, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            Image(systemName: progress.isExplored ? "checkmark" : "map.fill")
                .font(.system(size: size * 0.36, weight: .semibold))
                .foregroundStyle(progress.isExplored ? Color.white : Theme.secondaryText)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Etichetta di una zona: nome e posti visitati, con il colore della mappa.
private struct ZoneChip: View {
    let progress: ZoneProgress
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if progress.isExplored {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(Theme.visited)
                }
                Text(progress.zone.name)
                    .foregroundStyle(.primary)
                Text("\(progress.visited)/\(progress.total)")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, 14)
            .frame(minHeight: 40)
            .background(
                progress.isStarted ? Theme.visited.opacity(0.08 + 0.16 * progress.level) : Theme.raised,
                in: Capsule()
            )
            .overlay {
                Capsule().strokeBorder(isSelected ? Color.primary : Theme.border, lineWidth: isSelected ? 2 : 1)
            }
            .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(String(localized: "\(progress.zone.name): \(progress.visited) posti visitati su \(progress.total)\(progress.isExplored ? String(localized: ", esplorata") : "")"))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
