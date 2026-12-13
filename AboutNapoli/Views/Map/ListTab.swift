import SwiftUI
import SwiftData

/// The Elenco tab, which also holds the calendar. From the top: Pulcì's tour generator
/// (`TourGeneratorSection`, one of the main features, so the first thing you see), the saved places
/// grouped by zone or by type (`SavedListView`), "In programma" (the outings day by day, `AgendaSection`),
/// the upcoming events, the iPhone calendar switch and the app language.
/// After "Rimuovi" or "Aggiungi al calendario" a message appears at the bottom, with "Annulla" when it makes sense.
struct ListTab: View {
    @Environment(\.modelContext) private var context
    @Environment(AppNavigation.self) private var navigation
    @Environment(PlaceStore.self) private var store
    @Environment(PhoneCalendar.self) private var phone

    @Namespace private var zoom
    @State private var toasts = ToastPresenter()

    var body: some View {
        @Bindable var navigation = navigation
        NavigationStack(path: $navigation.listPath) {
            ScrollView {
                VStack(alignment: .leading, spacing: 30) {
                    TourGeneratorSection()
                    SavedListView(onScheduled: showScheduledToast, onRemoved: showRemovedToast)
                    AgendaSection(onScheduled: showScheduledToast)
                    CityEventsSection(onAdded: showScheduledToast)
                    PhoneCalendarSection()
                    AppLanguageSection()
                }
                .padding(.horizontal, Theme.screenMargin)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .background(Theme.background)
            .navigationTitle(String(localized: "Elenco"))
            .appDestinations(zoom: zoom)
            .toast(toasts)
        }
    }

    /// "Aggiunto al calendario · domani, 15:00"
    private func showScheduledToast(_ date: Date) {
        toasts.show(ToastMessage(icon: "checkmark", text: String(localized: "Aggiunto al calendario · \(DateFormatting.toast(date))")))
    }

    /// "Tolto dai salvati · Annulla": the place comes back with its outing in the calendar.
    private func showRemovedToast(_ removed: CalendarActions.RemovedSaved) {
        toasts.show(.removedFromSaved(removed, icon: "trash") {
            toasts.hide()
            Task { @MainActor in
                await CalendarActions.restore(removed, context: context, places: store, phone: phone)
            }
        })
    }
}

#Preview {
    ListTab()
        .previewEnvironment()
}
