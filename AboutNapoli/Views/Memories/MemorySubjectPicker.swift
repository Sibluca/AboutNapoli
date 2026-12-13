import SwiftUI
import SwiftData

/// "Dove": the suggested places, your tours, "In giro per Napoli" and all the places, with search.
struct MemorySubjectPicker: View {
    @Binding var selection: MemorySubject
    let suggestions: [MemorySuggestion]

    @Environment(\.dismiss) private var dismiss
    @Environment(PlaceStore.self) private var store
    @Query private var saved: [SavedPlace]
    @Query private var memories: [PhotoMemory]
    @State private var query = ""
    @StoredItineraryPreferences private var itineraryPreferences

    /// Pulcì's tours with your saved places, by zone.
    private var itineraries: [Zone: Itinerary] {
        let savedPlaces = saved.compactMap { store.place(id: $0.placeID) }
        // A zone can have several tours: for the photos the first one is enough.
        return Dictionary(
            ItineraryPlanner.itineraries(for: savedPlaces, preferences: itineraryPreferences).map { ($0.zone, $0) },
            uniquingKeysWith: { first, _ in first }
        )
    }

    /// The tours of your saved places, plus those that already have photos.
    private var itineraryZones: [Zone] {
        var zones = Set(itineraries.keys)
        memories.compactMap { $0.itineraryZone.flatMap(Zone.init(rawValue:)) }.forEach { zones.insert($0) }
        if case .itinerary(let zone) = selection { zones.insert(zone) }
        return zones.sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
    }

    /// All the places in alphabetical order.
    private var allPlaces: [Place] {
        store.places.sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
    }

    /// The places whose name or zone contains the search text.
    private var results: [Place] {
        let text = query.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return [] }
        return allPlaces.filter {
            $0.title.range(of: text, options: [.caseInsensitive, .diacriticInsensitive]) != nil
                || $0.zone.name.range(of: text, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }

    var body: some View {
        List {
            Group {
                if query.isEmpty {
                    if !suggestions.isEmpty {
                        Section(String(localized: "Suggeriti")) {
                            ForEach(suggestions) { suggestion in
                                row(suggestion.subject, detail: suggestion.reason)
                            }
                        }
                    }
                    if !itineraryZones.isEmpty {
                        Section(String(localized: "I tuoi itinerari")) {
                            let current = itineraries
                            ForEach(itineraryZones, id: \.self) { zone in
                                row(.itinerary(zone), detail: current[zone]?.subtitle ?? String(localized: "Giro con le tue foto"))
                            }
                        }
                    }
                    Section {
                        row(.city, detail: String(localized: "Foto senza un posto preciso"))
                    }
                    Section(String(localized: "Tutti i posti")) {
                        ForEach(allPlaces) { place in
                            row(.place(place.id), detail: place.zone.name)
                        }
                    }
                } else if results.isEmpty {
                    ContentUnavailableView.search(text: query)
                } else {
                    ForEach(results) { place in
                        row(.place(place.id), detail: place.zone.name)
                    }
                }
            }
            .listRowBackground(Theme.raised)
        }
        .themedList()
        .listStyle(.insetGrouped)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: String(localized: "Cerca un posto o una zona"))
        .navigationTitle(String(localized: "Dove"))
        .navigationBarTitleDisplayMode(.inline)
    }

    /// A selectable row, with the check mark on the current choice.
    private func row(_ subject: MemorySubject, detail: String?) -> some View {
        Button {
            selection = subject
            dismiss()
        } label: {
            HStack(spacing: 12) {
                MemorySubjectRow(subject: subject, detail: detail)
                Spacer(minLength: 8)
                if subject == selection {
                    Image(systemName: "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(subject == selection ? .isSelected : [])
    }
}
