import SwiftUI
import CoreLocation

/// "Sto girando": il giro passo passo, mentre lo fai.
/// In alto la mappa con le tappe fatte spuntate; poi la tappa di adesso, con quanto manca dal telefono
/// ("a 4 minuti a piedi"), "Portami lì", "Scatta al volo" (foto del posto e tua, come BeReal) e "Fatto, avanti".
/// Le tappe fatte restano segnate per tutta la giornata, anche se chiudi l'app.
/// Le visite restano quelle segnate dalla posizione: "Fatto" sposta solo il giro avanti.
/// In alto a destra, e alla fine del giro, la cartolina con le tue foto da condividere.
struct TourView: View {
    let itinerary: Itinerary

    @Environment(\.dismiss) private var dismiss
    @Environment(LocationService.self) private var location
    @Environment(\.openURL) private var openURL
    @AppStorage("tourItinerary") private var storedItinerary = ""
    @AppStorage("tourDay") private var storedDay: Double = 0
    @AppStorage("tourDone") private var storedDone = ""

    @State private var shotPlace: Place?
    @State private var detailPlace: Place?
    @State private var toast: ToastMessage?
    /// La cartolina del giro con le tue foto, da condividere.
    @State private var showsPostcard = false

    /// Sotto questa distanza sei alla tappa.
    private let hereRadius: CLLocationDistance = 70

    // MARK: - Stato del giro

    private var isToday: Bool {
        Calendar.current.isDateInToday(Date(timeIntervalSince1970: storedDay))
    }

    private var done: Set<String> {
        guard storedItinerary == itinerary.id, isToday else { return [] }
        return Set(storedDone.split(separator: ",").map(String.init))
    }

    private var currentIndex: Int? {
        itinerary.stops.firstIndex { !done.contains($0.id) }
    }

    private func setDone(_ ids: Set<String>) {
        storedItinerary = itinerary.id
        storedDay = Calendar.current.startOfDay(for: .now).timeIntervalSince1970
        storedDone = itinerary.stops.map(\.id).filter(ids.contains).joined(separator: ",")
    }

    private func toggle(_ place: Place) {
        var ids = done
        if ids.contains(place.id) { ids.remove(place.id) } else { ids.insert(place.id) }
        withAnimation(.snappy) { setDone(ids) }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    progressHeader

                    ItineraryMap(itinerary: itinerary, doneIDs: done)
                        .frame(height: 220)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))

                    if let index = currentIndex {
                        currentCard(itinerary.stops[index], index: index)
                    } else {
                        finishedCard
                    }

                    stopsList
                }
                .padding(.horizontal, Theme.screenMargin)
                .padding(.vertical, 8)
            }
            .background(Theme.background)
            .navigationTitle(String(localized: "Sto girando"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(String(localized: "Fine")) { dismiss() }
                        .accessibilityHint(String(localized: "Le tappe fatte restano segnate per oggi"))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showsPostcard = true
                    } label: {
                        Label(String(localized: "Cartolina"), systemImage: "rectangle.portrait.on.rectangle.portrait.angled")
                    }
                    .accessibilityHint(String(localized: "La cartolina del giro con le tue foto, da condividere"))
                }
            }
            .fullScreenCover(item: $shotPlace) { place in
                QuickShotView(place: place) {
                    show(ToastMessage(icon: "camera.fill", text: String(localized: "Foto salvata nei Ricordi")))
                }
            }
            .sheet(item: $detailPlace) { place in
                PlaceDetailSheet(place: place)
            }
            .sheet(isPresented: $showsPostcard) {
                PostcardView(itinerary: itinerary)
            }
            .overlay(alignment: .bottom) {
                if let toast {
                    ToastView(message: toast)
                        .padding(.bottom, 12)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
    }

    // MARK: - Parti

    private var progressHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(itinerary.title)
                .font(.title3.bold())
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 4) {
                ForEach(itinerary.stops) { place in
                    Capsule()
                        .fill(done.contains(place.id) ? Theme.visited : Theme.border)
                        .frame(height: 6)
                }
            }
            .accessibilityElement()
            .accessibilityLabel(String(localized: "\(done.count) tappe fatte su \(itinerary.stops.count)"))
            Text(currentIndex.map { String(localized: "Tappa \($0 + 1) di \(itinerary.stops.count)") } ?? String(localized: "Tutte le \(itinerary.stops.count) tappe fatte"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private func currentCard(_ place: Place, index: Int) -> some View {
        let distance = VisitTracker.distance(to: place, from: location.lastLocation)
        let isHere = distance.map { $0 <= hereRadius } ?? false

        return VStack(alignment: .leading, spacing: 14) {
            Button {
                detailPlace = place
            } label: {
                HStack(spacing: 14) {
                    PlaceThumbnail(place: place, size: 64)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(isHere ? String(localized: "Sei qui") : (index == 0 ? String(localized: "Prima tappa") : String(localized: "Prossima tappa")))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(isHere ? Theme.visited : Theme.accent)
                        Text(place.title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.leading)
                        if let line = distanceLine(to: place, index: index, distance: distance, isHere: isHere) {
                            Label(line, systemImage: isHere ? "checkmark.seal.fill" : "figure.walk")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(String(localized: "Apre la scheda del posto"))

            if isHere {
                if QuickShotCamera.isAvailable {
                    Button {
                        shotPlace = place
                    } label: {
                        Label(String(localized: "Scatta al volo"), systemImage: "camera.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .prominentActionStyle()
                    .controlSize(.large)
                }
            } else {
                Button {
                    if place.zone.isOutsideCity, (distance ?? 0) > 2_000 {
                        MapsLauncher.openRoute(to: MapsLauncher.mapItem(for: place))
                    } else {
                        MapsLauncher.openDirections(to: place, mode: .walking)
                    }
                } label: {
                    Label(String(localized: "Portami lì"), systemImage: "figure.walk")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .prominentActionStyle()
                .controlSize(.large)
            }

            HStack(spacing: 10) {
                if !isHere, QuickShotCamera.isAvailable {
                    Button {
                        shotPlace = place
                    } label: {
                        Label(String(localized: "Scatta"), systemImage: "camera")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .controlSize(.large)
                    .tint(Theme.accent)
                }
                Button {
                    toggle(place)
                } label: {
                    Label(index == itinerary.stops.count - 1 ? String(localized: "Fatto, fine del giro") : String(localized: "Fatto, avanti"), systemImage: "checkmark")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
                .tint(Theme.visited)
                .sensoryFeedback(.success, trigger: done.count)
            }

            // Senza posizione non si sa quanto manca: lo si chiede qui, dove serve.
            if !location.isAuthorized {
                Button {
                    if location.isDenied {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    } else {
                        location.requestPermission()
                    }
                } label: {
                    Label(
                        location.isDenied
                            ? String(localized: "Per sapere quanto manca, attiva la posizione in Impostazioni")
                            : String(localized: "Attiva la posizione: ti dico quanto manca e quando sei arrivato"),
                        systemImage: "location"
                    )
                    .font(.footnote)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                .tint(Theme.accent)
            }
        }
        .padding(16)
        .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
    }

    /// "a 4 minuti a piedi · 300 m" dal telefono; senza posizione, il tempo dalla tappa prima.
    private func distanceLine(to place: Place, index: Int, distance: CLLocationDistance?, isHere: Bool) -> String? {
        if isHere { return String(localized: "Goditela: quando hai finito tocca «Fatto»") }
        if let distance {
            let minutes = max(1, Int((distance * ItineraryPlanner.detourFactor / ItineraryPlanner.walkingMetersPerMinute).rounded()))
            if distance > 3_000 {
                return String(localized: "a \(DateFormatting.distance(distance)) da te")
            }
            return String(localized: "a \(minutes) \(minutes == 1 ? String(localized: "minuto") : String(localized: "minuti")) a piedi · \(DateFormatting.distance(distance))")
        }
        guard index > 0, index - 1 < itinerary.legs.count else { return nil }
        let leg = itinerary.legs[index - 1]
        return leg.mode == .walking
            ? String(localized: "circa \(leg.minutes) min a piedi dalla tappa prima")
            : String(localized: "circa \(DateFormatting.duration(leg.minutes)) con i mezzi o in auto dalla tappa prima")
    }

    private var finishedCard: some View {
        VStack(spacing: 12) {
            PulciMascot(pose: .celebrate)
                .frame(width: 120, height: 120)
                .accessibilityHidden(true)
            Text(String(localized: "Giro finito!"))
                .font(.title2.bold())
            Text(String(localized: "Hai fatto tutte le \(itinerary.stops.count) tappe. Le foto scattate sono nei Ricordi."))
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                showsPostcard = true
            } label: {
                Label(String(localized: "Crea la cartolina del giro"), systemImage: "rectangle.portrait.on.rectangle.portrait.angled")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .prominentActionStyle()
            .controlSize(.large)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
    }

    /// Tutte le tappe: si spuntano (o si tolgono) anche a mano, in qualsiasi ordine.
    private var stopsList: some View {
        VStack(alignment: .leading, spacing: 10) {
            DetailSectionTitle(text: String(localized: "Le tappe"))
            VStack(spacing: 0) {
                ForEach(Array(itinerary.stops.enumerated()), id: \.element.id) { index, place in
                    let isDone = done.contains(place.id)
                    Button {
                        toggle(place)
                    } label: {
                        HStack(spacing: 12) {
                            if isDone {
                                PinDot(state: .visited, size: 28)
                            } else {
                                NumberPin(number: index + 1)
                            }
                            Text(place.title)
                                .font(.body)
                                .foregroundStyle(isDone ? .secondary : .primary)
                                .strikethrough(isDone, color: .secondary)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                            Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(isDone ? Theme.visited : Color.secondary)
                        }
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(index + 1). \(place.title)")
                    .accessibilityValue(isDone ? "fatta" : String(localized: "da fare"))
                    .accessibilityHint(isDone ? String(localized: "Tocca per toglierla dalle fatte") : String(localized: "Tocca per segnarla come fatta"))
                    if index < itinerary.stops.count - 1 {
                        Divider().padding(.leading, 40)
                    }
                }
            }
            .padding(.horizontal, 16)
            .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
        }
    }

    private func show(_ message: ToastMessage) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { toast = message }
        Task { @MainActor in
            try? await Task.sleep(for: message.duration)
            withAnimation(.easeOut(duration: 0.25)) { toast = nil }
        }
    }
}
