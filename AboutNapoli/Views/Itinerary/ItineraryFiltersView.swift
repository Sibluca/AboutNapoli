import SwiftUI

/// "Filtri degli itinerari": come ti muovi, quanto possono distare le tappe e quanto tempo hai.
/// Le scelte restano sull'iPhone e valgono per tutti i giri di Pulcì.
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
                        Picker("Come ti muovi?", selection: $travel) {
                            ForEach(ItineraryPreferences.Travel.allCases) { option in
                                Text(option.label).tag(option)
                            }
                        }
                        .pickerStyle(.segmented)
                    } header: {
                        Text("Come ti muovi?")
                    } footer: {
                        Text(travel == .walking
                             ? "Tutte le tappe a piedi, vicine tra loro."
                             : "Le tappe più lontane le raggiungi con i mezzi o in auto, al massimo mezz'ora per tratto.")
                    }

                    // Menu a tendina: tutto sta a metà schermo e dietro si vede il giro che cambia.
                    Section {
                        Picker("Tra le tappe", selection: $spacing) {
                            ForEach(ItineraryPreferences.Spacing.allCases) { option in
                                Text(option.label).tag(option)
                            }
                        }
                        Picker("Tempo", selection: $length) {
                            ForEach(ItineraryPreferences.Length.allCases) { option in
                                Text(option.label).tag(option)
                            }
                        }
                    } footer: {
                        Text("I tempi tengono conto delle visite e degli spostamenti.")
                    }
                }
                .listRowBackground(Theme.raised)
            }
            .themedList()
            .tint(Theme.accent)
            .navigationTitle("Filtri degli itinerari")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fine") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

/// Il pulsante che apre i filtri degli itinerari.
struct ItineraryFiltersButton: View {
    @State private var showsFilters = false

    var body: some View {
        Button {
            showsFilters = true
        } label: {
            Label("Filtri", systemImage: "slider.horizontal.3")
        }
        .accessibilityHint("Come ti muovi, distanza tra le tappe e durata del giro")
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
