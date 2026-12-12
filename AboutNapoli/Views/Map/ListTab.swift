import SwiftUI
import SwiftData

/// Scheda Elenco, che contiene anche il calendario. Dall'alto: il generatore di giri di Pulcì
/// (`TourGeneratorSection`, una delle funzioni principali, quindi la prima cosa che si vede), i posti salvati
/// raggruppati per zona o per tipo (`SavedListView`), "In programma" (le uscite giorno per giorno, `AgendaSection`),
/// gli eventi in arrivo e l'interruttore del calendario dell'iPhone.
/// Dopo "Rimuovi" o "Aggiungi al calendario" compare in basso un messaggio, con "Annulla" quando serve.
struct ListTab: View {
    @Environment(\.modelContext) private var context
    @Environment(AppNavigation.self) private var navigation
    @Environment(PlaceStore.self) private var store
    @Environment(PhoneCalendar.self) private var phone

    @Namespace private var zoom
    @State private var toast: ToastMessage?
    @State private var toastTask: Task<Void, Never>?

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
            .overlay(alignment: .bottom) {
                if let toast {
                    ToastView(message: toast)
                        .padding(.bottom, 12)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
    }

    private func showScheduledToast(_ date: Date) {
        showToast(ToastMessage(icon: "checkmark", text: String(localized: "Aggiunto al calendario · \(DateFormatting.toast(date))")))
    }

    /// "Tolto dai salvati · Annulla": il posto torna con la sua uscita in calendario.
    private func showRemovedToast(_ removed: CalendarActions.RemovedSaved) {
        let text = removed.scheduledDate == nil ? String(localized: "Tolto dai salvati") : String(localized: "Tolto dai salvati e dal calendario")
        showToast(ToastMessage(icon: "trash", text: text, undo: {
            withAnimation(.easeOut(duration: 0.2)) { toast = nil }
            Task { @MainActor in
                await CalendarActions.restore(removed, context: context, places: store, phone: phone)
            }
        }))
    }

    private func showToast(_ message: ToastMessage) {
        toastTask?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { toast = message }
        toastTask = Task { @MainActor in
            try? await Task.sleep(for: message.duration)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) { toast = nil }
        }
    }
}

#Preview {
    ListTab()
        .environment(AppNavigation())
        .previewEnvironment()
}
