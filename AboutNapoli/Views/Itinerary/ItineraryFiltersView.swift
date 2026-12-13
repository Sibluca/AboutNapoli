import SwiftUI

/// "Filtri degli itinerari": how you move, how far apart the stops may be and how much time you have.
/// The choices stay on the iPhone and apply to all of Pulcì's tours.
struct ItineraryFiltersView: View {
    @AppStorage(ItineraryPreferences.travelKey) private var travel: ItineraryPreferences.Travel = .walking
    @AppStorage(ItineraryPreferences.spacingKey) private var spacing: ItineraryPreferences.Spacing = .close
    @AppStorage(ItineraryPreferences.lengthKey) private var length: ItineraryPreferences.Length = .half

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section {
                        Picker(String(localized: "Come ti muovi?"), selection: $travel) {
                            ForEach(ItineraryPreferences.Travel.allCases) { option in
                                Text(option.label).tag(option)
                            }
                        }
                        .pickerStyle(.segmented)
                    } header: {
                        Text(String(localized: "Come ti muovi?"))
                    } footer: {
                        Text(travel == .walking
                             ? String(localized: "Tutte le tappe a piedi, vicine tra loro.")
                             : String(localized: "Le tappe più lontane le raggiungi con i mezzi o in auto, al massimo mezz'ora per tratto."))
                    }

                    // Drop-down menus: everything fits in half the screen and the tour changing shows behind.
                    Section {
                        Picker(String(localized: "Tra le tappe"), selection: $spacing) {
                            ForEach(ItineraryPreferences.Spacing.allCases) { option in
                                Text(option.label).tag(option)
                            }
                        }
                        Picker(String(localized: "Tempo"), selection: $length) {
                            ForEach(ItineraryPreferences.Length.allCases) { option in
                                Text(option.label).tag(option)
                            }
                        }
                    } footer: {
                        Text(String(localized: "I tempi tengono conto delle visite e degli spostamenti."))
                    }
                }
                .listRowBackground(Theme.raised)
            }
            .themedList()
            .tint(Theme.accent)
            .navigationTitle(String(localized: "Filtri degli itinerari"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Fine")) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

/// The button that opens the tour filters.
struct ItineraryFiltersButton: View {
    @State private var showsFilters = false

    var body: some View {
        Button {
            showsFilters = true
        } label: {
            Label(String(localized: "Filtri"), systemImage: "slider.horizontal.3")
        }
        .accessibilityHint(String(localized: "Come ti muovi, distanza tra le tappe e durata del giro"))
        .sheet(isPresented: $showsFilters) {
            ItineraryFiltersView()
        }
    }
}

#Preview {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            ItineraryFiltersView()
        }
}
