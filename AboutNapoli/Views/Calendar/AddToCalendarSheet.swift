import SwiftUI
import SwiftData

/// "Aggiungi" in "In programma" (Elenco): pick a saved place, then when to go.
/// With `day` the day is already proposed.
struct AddToCalendarSheet: View {
    var day: Date? = nil
    var onScheduled: (Date) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(PlaceStore.self) private var store
    @Environment(AppNavigation.self) private var navigation
    @Query(sort: \SavedPlace.savedAt, order: .reverse) private var saved: [SavedPlace]

    private var unscheduled: [SavedPlace] { saved.filter { $0.scheduledDate == nil } }
    private var scheduled: [SavedPlace] { saved.filter { $0.scheduledDate != nil } }

    var body: some View {
        NavigationStack {
            Group {
                if saved.isEmpty {
                    ContentUnavailableView {
                        Label(String(localized: "Nessun posto salvato"), systemImage: "heart")
                    } description: {
                        Text(String(localized: "Metti «Mi piace» ai posti in Scopri: poi potrai sceglierli qui."))
                    } actions: {
                        Button(String(localized: "Vai a Scopri")) {
                            dismiss()
                            navigation.openDiscover()
                        }
                        .tint(Theme.accent)
                    }
                } else {
                    List {
                        Group {
                            if !unscheduled.isEmpty {
                                Section(String(localized: "Da programmare")) {
                                    ForEach(unscheduled) { item in row(item) }
                                }
                            }
                            if !scheduled.isEmpty {
                                Section {
                                    ForEach(scheduled) { item in row(item) }
                                } header: {
                                    Text(String(localized: "Già in calendario"))
                                } footer: {
                                    Text(String(localized: "Sceglierne uno lo sposta al giorno nuovo."))
                                }
                            }
                        }
                        .listRowBackground(Theme.raised)
                    }
                    .themedList()
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle(day.map { String(localized: "Aggiungi a \(DateFormatting.dayChip($0).lowercasedFirstLetterIfRelative)") } ?? String(localized: "Aggiungi un'uscita"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Annulla")) { dismiss() }
                }
            }
        }
    }

    /// A saved place that opens "Quando ci vai?"; scheduled ones show their current date.
    @ViewBuilder
    private func row(_ item: SavedPlace) -> some View {
        if let place = store.place(id: item.placeID) {
            NavigationLink {
                ScheduleForm(savedPlace: item, place: place, initialDay: day) { date in
                    onScheduled(date)
                    dismiss()
                }
                .background(Theme.background)
            } label: {
                PlaceRow(place: place, detail: item.scheduledDate.map { .scheduled($0) } ?? .subtitle)
            }
        }
    }
}

private extension String {
    /// "Oggi" → "oggi", "Sab 12" stays as it is.
    var lowercasedFirstLetterIfRelative: String {
        (self == String(localized: "Oggi") || self == String(localized: "Domani")) ? lowercased() : self
    }
}
