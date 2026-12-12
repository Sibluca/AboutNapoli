import SwiftUI
import SwiftData
import MapKit

/// Scheda del posto. In alto la foto, il nome, la breve descrizione e dove si trova;
/// poi "Dove si trova" con i tre modi per arrivarci (auto, a piedi, mezzi), la storia e i tuoi ricordi.
/// La visita si segna da sola con la posizione (`VisitTracker`). Si salva con il cuore in alto a destra.
/// Si apre come pagina (con uno zoom dalla card di Scopri) oppure come foglio con `PlaceDetailSheet`.
struct PlaceDetailView: View {
    let place: Place

    @Environment(\.modelContext) private var context
    @Environment(LocationService.self) private var location
    @Environment(PhoneCalendar.self) private var phone
    @Environment(PlaceStore.self) private var store
    @Query private var saved: [SavedPlace]
    @Query private var visits: [VisitedPlace]

    @State private var mapItem: MKMapItem?
    @State private var isHistoryExpanded = false
    /// Il nome del posto compare nella barra quando il titolo grande è uscito dallo schermo.
    @State private var showsBarTitle = false
    /// "Tolto dai salvati · Annulla" dopo aver tolto il cuore.
    @State private var toast: ToastMessage?
    @State private var toastTask: Task<Void, Never>?

    private var savedEntry: SavedPlace? { saved.first { $0.placeID == place.id } }
    private var visit: VisitedPlace? { visits.first { $0.placeID == place.id } }

    /// Il posto in Apple Mappe, solo se è davvero lui (non il ristorante accanto).
    private var appleItem: MKMapItem? {
        mapItem.flatMap { MapsLauncher.isSamePlace($0, as: place) ? $0 : nil }
    }

    /// Il posto in Apple Mappe (se trovato), altrimenti le nostre coordinate, già verificate.
    private var routeItem: MKMapItem { appleItem ?? MapsLauncher.mapItem(for: place) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                header
                locationSection
                PlaceInfoSection(place: place, appleItem: appleItem)
                PlaceEventsSection(place: place)
                historySection
                PlaceMemoriesSection(place: place)
            }
            .padding(.horizontal, Theme.screenMargin)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .background(Theme.background)
        .softTopScrollEdge()
        .onScrolledPast(320) { showsBarTitle = $0 }
        .navigationTitle(showsBarTitle ? place.title : "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                saveButton
            }
        }
        .sensoryFeedback(.success, trigger: savedEntry != nil)
        .overlay(alignment: .bottom) {
            if let toast {
                ToastView(message: toast)
                    .padding(.bottom, 12)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .task { await loadMapData() }
    }

    // MARK: - In alto

    private var header: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Il credito della foto è uno solo: quello completo qui sotto (autore, licenza, fonte, modifiche).
            // Senza foto l'immagine viene da Apple Mappe e il suo credito resta sull'immagine.
            PlaceArtwork(place: place, iconSize: 84, showsAttribution: !PlacePhotos.hasPhoto(place.id), attributionAlignment: .bottomTrailing)
                .frame(height: 200)
                .frame(maxWidth: .infinity)
                .overlay(alignment: .topLeading) {
                    HStack(spacing: 8) {
                        if place.hiddenGem {
                            HiddenGemChip()
                        }
                        if visit != nil {
                            ImageChip(title: String(localized: "Visitato"), symbol: "checkmark.seal.fill")
                        }
                    }
                    .padding(12)
                }
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))

            if let credit = PlacePhotos.credits[place.id], PlacePhotos.hasPhoto(place.id) {
                photoCredit(credit)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(place.title)
                    .font(.title.bold())
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)

                Text(place.summary)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: 6) {
                    Label(positionLine, systemImage: "mappin.and.ellipse")
                    Label(String(localized: "\(place.category.name) · visita di \(place.durationLabel)"), systemImage: place.category.symbol)
                    if let visit {
                        // La visita la segna il telefono quando sei sul posto.
                        Label(String(localized: "Ci sei stato il \(DateFormatting.shortDay(visit.visitedAt))"), systemImage: "checkmark.seal.fill")
                            .foregroundStyle(Theme.visited)
                    }
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                .padding(.top, 4)
            }
        }
    }

    /// Il credito completo della foto, come chiedono le licenze libere: autore, licenza, fonte, modifiche.
    /// Tocca per aprire la pagina della foto su Wikimedia Commons.
    @ViewBuilder
    private func photoCredit(_ credit: PhotoCredit) -> some View {
        if let url = URL(string: credit.source) {
            Link(destination: url) {
                Label(credit.fullLine, systemImage: credit.isPainting ? "paintpalette" : "camera")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, -6)
            .accessibilityHint(String(localized: "Apre la foto su Wikimedia Commons"))
        }
    }

    /// "Rione Sanità · a 1,2 km da te"
    private var positionLine: String {
        guard let meters = VisitTracker.distance(to: place, from: location.lastLocation) else {
            return place.zone.name
        }
        return String(localized: "\(place.zone.name) · a \(DateFormatting.distance(meters)) da te")
    }

    // MARK: - Dove si trova e Portami lì

    private var locationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            DetailSectionTitle(text: String(localized: "Dove si trova"))

            VStack(spacing: 0) {
                // Si ingrandisce e si allontana con due dita (o doppio tocco). Niente spostamento con un dito:
                // la mappa sta dentro una pagina che scorre, e un dito deve far scorrere la pagina.
                // Per il percorso c'è "Apri in Mappe" qui sotto.
                Map(
                    initialPosition: .region(MKCoordinateRegion(center: place.coordinate, latitudinalMeters: 600, longitudinalMeters: 600)),
                    interactionModes: [.zoom]
                ) {
                    Marker(place.title, systemImage: place.symbol, coordinate: place.coordinate)
                        .tint(place.category.color)
                }
                .mapStyle(.standard(elevation: .flat, pointsOfInterest: .including([.publicTransport])))
                .mapConnectionNotice()
                .frame(height: 170)
                .accessibilityLabel(String(localized: "Mappa di \(place.title)"))

                Button {
                    MapsLauncher.openRoute(to: routeItem)
                } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(addressLine)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                            Text(String(localized: "Apri in Mappe"))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 8)
                        Image(systemName: "arrow.up.forward")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                    }
                    .padding(14)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "Dove si trova: \(addressLine)"))
                .accessibilityHint(String(localized: "Apre il percorso in Apple Mappe"))
            }
            .background(Theme.raised)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))

            // Tre modi per arrivarci: in auto a sinistra, a piedi al centro (il più usato in città), con i mezzi a destra.
            HStack(spacing: 10) {
                travelCircle(.driving, label: String(localized: "Portami lì in auto"))

                Button {
                    MapsLauncher.openDirections(to: routeItem, mode: .walking)
                } label: {
                    Label(String(localized: "Portami lì"), systemImage: "figure.walk")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .prominentActionStyle()
                .controlSize(.large)
                .accessibilityLabel(String(localized: "Portami lì a piedi"))

                travelCircle(.transit, label: String(localized: "Portami lì con i mezzi"))
            }
        }
    }

    /// Pulsante tondo per un modo di spostarsi: apre le indicazioni in Apple Mappe.
    private func travelCircle(_ mode: TravelMode, label: String) -> some View {
        Button {
            MapsLauncher.openDirections(to: routeItem, mode: mode)
        } label: {
            Image(systemName: mode.symbol)
                .font(.headline)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.circle)
        .controlSize(.large)
        .tint(Theme.accent)
        .accessibilityLabel(label)
    }

    /// Indirizzo dal risultato di Apple Mappe, altrimenti la zona.
    private var addressLine: String {
        if let placemark = appleItem?.placemark {
            let street = [placemark.thoroughfare, placemark.subThoroughfare].compactMap { $0 }.joined(separator: " ")
            if !street.isEmpty {
                return [street, placemark.locality].compactMap { $0 }.joined(separator: ", ")
            }
        }
        return place.zone.name
    }

    // MARK: - La storia

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            DetailSectionTitle(text: String(localized: "La storia"))

            Text(place.history)
                .font(.body)
                .foregroundStyle(.primary)
                .lineSpacing(3)
                .lineLimit(isHistoryExpanded ? nil : 6)
                .fixedSize(horizontal: false, vertical: true)

            if place.history.count > 280 {
                Button(isHistoryExpanded ? String(localized: "Mostra meno") : String(localized: "Continua a leggere")) {
                    withAnimation(.easeInOut(duration: 0.25)) { isHistoryExpanded.toggle() }
                }
                .font(.subheadline.weight(.semibold))
                .tint(Theme.accent)
                .frame(minHeight: 44)
            }
        }
    }

    // MARK: - Salva

    private var saveButton: some View {
        Button {
            if let savedEntry {
                var removed: CalendarActions.RemovedSaved?
                withAnimation { removed = CalendarActions.removeSaved(savedEntry, context: context, phone: phone) }
                if let removed { showRemovedToast(removed) }
            } else {
                withAnimation {
                    context.savePlace(id: place.id)
                    context.recordSwipe(placeID: place.id, liked: true)
                }
                hideToast()
            }
        } label: {
            Image(systemName: savedEntry == nil ? "heart" : "heart.fill")
                .symbolEffect(.bounce, value: savedEntry != nil)
        }
        .tint(Theme.accent)
        .accessibilityLabel(savedEntry == nil ? String(localized: "Salva") : String(localized: "Rimuovi dai salvati"))
    }

    /// Togliere il cuore cancella anche l'uscita in calendario: per qualche secondo si può tornare indietro.
    private func showRemovedToast(_ removed: CalendarActions.RemovedSaved) {
        let text = removed.scheduledDate == nil ? String(localized: "Tolto dai salvati") : String(localized: "Tolto dai salvati e dal calendario")
        let message = ToastMessage(icon: "heart.slash", text: text, undo: {
            hideToast()
            Task { @MainActor in
                await CalendarActions.restore(removed, context: context, places: store, phone: phone)
            }
        })
        toastTask?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { toast = message }
        toastTask = Task { @MainActor in
            try? await Task.sleep(for: message.duration)
            guard !Task.isCancelled else { return }
            hideToast()
        }
    }

    private func hideToast() {
        toastTask?.cancel()
        guard toast != nil else { return }
        withAnimation(.easeOut(duration: 0.2)) { toast = nil }
    }

    private func loadMapData() async {
        mapItem = await MapsLauncher.resolve(place)
    }
}

/// Titolo di una sezione della scheda.
struct DetailSectionTitle: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.title3.bold())
            .foregroundStyle(.primary)
            .accessibilityAddTraits(.isHeader)
    }
}

/// La scheda del posto dentro un foglio, con "Chiudi" in alto a sinistra.
/// Si usa dove la scheda si apre sopra un'altra schermata (salvati, itinerari).
struct PlaceDetailSheet: View {
    let place: Place
    @Environment(\.dismiss) private var dismiss
    @Namespace private var zoom

    var body: some View {
        NavigationStack {
            PlaceDetailView(place: place)
                .appDestinations(zoom: zoom)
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

#Preview {
    if let place = PreviewData.store.places.first {
        NavigationStack {
            PlaceDetailView(place: place)
        }
        .previewEnvironment()
    }
}
