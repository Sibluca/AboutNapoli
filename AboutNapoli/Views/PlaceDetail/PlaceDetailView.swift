import SwiftUI
import SwiftData
import MapKit

/// A place's detail page. At the top the photo, the name, the short description and where it is;
/// then "Dove si trova" with the three ways to get there (car, on foot, transport), the useful information,
/// the upcoming events, the story and your memories. The visit is marked by itself from the position
/// (`VisitTracker`). The heart at the top right saves the place.
/// It opens as a page (zooming out of the Scopri card) or as a sheet with `PlaceDetailSheet`.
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
    /// The place's name appears in the bar once the large title has scrolled off screen.
    @State private var showsBarTitle = false
    /// "Tolto dai salvati · Annulla" after removing the heart.
    @State private var toasts = ToastPresenter()

    private var savedEntry: SavedPlace? { saved.first { $0.placeID == place.id } }
    private var visit: VisitedPlace? { visits.first { $0.placeID == place.id } }

    /// The place in Apple Maps, only when it really is this place (not the restaurant next door).
    private var appleItem: MKMapItem? {
        mapItem.flatMap { MapsLauncher.isSamePlace($0, as: place) ? $0 : nil }
    }

    /// The place in Apple Maps (if found), otherwise our own checked coordinates.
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
        .toast(toasts)
        .task { mapItem = await MapsLauncher.resolve(place) }
    }

    // MARK: - Top

    private var header: some View {
        VStack(alignment: .leading, spacing: 16) {
            // The photo has a single credit: the full one just below (author, license, source, changes).
            // Without a photo the picture comes from Apple Maps and its credit stays on the picture.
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
                        // The phone marks the visit when you are at the place.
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

    /// The photo's full credit, as free licenses require: author, license, source, changes.
    /// Tap it to open the photo's page on Wikimedia Commons.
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

    // MARK: - Where it is and "Portami lì"

    private var locationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            DetailSectionTitle(text: String(localized: "Dove si trova"))

            VStack(spacing: 0) {
                // Zooms in and out with two fingers (or a double tap). No panning with one finger:
                // the map sits in a scrolling page, and one finger must scroll the page.
                // For directions there is "Apri in Mappe" below.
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

            // Three ways to get there: by car on the left, on foot in the middle (the most used in town), by transport on the right.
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

    /// A round button for one way of travelling: opens the directions in Apple Maps.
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

    /// The address from the Apple Maps result, otherwise the zone.
    private var addressLine: String {
        if let placemark = appleItem?.placemark {
            let street = [placemark.thoroughfare, placemark.subThoroughfare].compactMap { $0 }.joined(separator: " ")
            if !street.isEmpty {
                return [street, placemark.locality].compactMap { $0 }.joined(separator: ", ")
            }
        }
        return place.zone.name
    }

    // MARK: - The story

    /// The story, shortened to six lines with "Continua a leggere" when it is long.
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

    // MARK: - Save

    /// The heart: saves the place, or removes it with a toast that can undo the removal.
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
                toasts.hide()
            }
        } label: {
            Image(systemName: savedEntry == nil ? "heart" : "heart.fill")
                .symbolEffect(.bounce, value: savedEntry != nil)
        }
        .tint(Theme.accent)
        .accessibilityLabel(savedEntry == nil ? String(localized: "Salva") : String(localized: "Rimuovi dai salvati"))
    }

    /// Removing the heart also deletes the outing in the calendar: for a few seconds it can be undone.
    private func showRemovedToast(_ removed: CalendarActions.RemovedSaved) {
        toasts.show(.removedFromSaved(removed, icon: "heart.slash") {
            toasts.hide()
            Task { @MainActor in
                await CalendarActions.restore(removed, context: context, places: store, phone: phone)
            }
        })
    }
}

/// The place's detail page inside a sheet, with the "×" at the top left.
/// Used where the page opens on top of another screen (tours, "Sto girando").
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
                        CloseButton { dismiss() }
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
