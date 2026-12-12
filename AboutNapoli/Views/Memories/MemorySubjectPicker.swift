import SwiftUI
import SwiftData

/// "Dove": i posti suggeriti, i tuoi itinerari, "In giro per Napoli" e tutti i posti, con la ricerca.
struct MemorySubjectPicker: View {
    @Binding var selection: MemorySubject
    let suggestions: [MemorySuggestion]

    @Environment(\.dismiss) private var dismiss
    @Environment(PlaceStore.self) private var store
    @Query private var saved: [SavedPlace]
    @Query private var memories: [PhotoMemory]
    @State private var query = ""
    @StoredItineraryPreferences private var itineraryPreferences

    /// Gli itinerari di Pulcì con i tuoi salvati, per zona.
    private var itineraries: [Zone: Itinerary] {
        let savedPlaces = saved.compactMap { store.place(id: $0.placeID) }
        // Una zona può avere più giri: per le foto basta il primo.
        return Dictionary(
            ItineraryPlanner.itineraries(for: savedPlaces, preferences: itineraryPreferences).map { ($0.zone, $0) },
            uniquingKeysWith: { first, _ in first }
        )
    }

    /// Gli itinerari dei tuoi salvati, più quelli che hanno già delle foto.
    private var itineraryZones: [Zone] {
        var zones = Set(itineraries.keys)
        memories.compactMap { $0.itineraryZone.flatMap(Zone.init(rawValue:)) }.forEach { zones.insert($0) }
        if case .itinerary(let zone) = selection { zones.insert(zone) }
        return zones.sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
    }

    private var allPlaces: [Place] {
        store.places.sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
    }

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
