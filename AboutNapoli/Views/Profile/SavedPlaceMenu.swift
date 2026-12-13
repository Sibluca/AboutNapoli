import SwiftUI

/// The ••• menu next to each saved place: story, map, calendar, directions, remove.
struct SavedPlaceMenu: View {
    let place: Place
    var onHistory: () -> Void
    var onDetail: () -> Void
    var onSchedule: () -> Void
    var onRemove: () -> Void

    var body: some View {
        Menu {
            Section {
                Button(String(localized: "La storia del posto"), systemImage: "book.fill", action: onHistory)
                Button(String(localized: "Mappa e indicazioni"), systemImage: "map.fill", action: onDetail)
            }
            Section {
                Button(String(localized: "Scegli quando andarci"), systemImage: "calendar.badge.plus", action: onSchedule)
                Button(String(localized: "Portami lì a piedi"), systemImage: "figure.walk") {
                    MapsLauncher.openDirections(to: place, mode: .walking)
                }
            }
            Button(String(localized: "Rimuovi dai salvati"), systemImage: "trash", role: .destructive, action: onRemove)
        } label: {
            MoreMenuLabel()
        }
        .accessibilityLabel(String(localized: "Opzioni per \(place.title)"))
    }
}

#Preview {
    if let place = PreviewData.store.places.first {
        SavedPlaceMenu(place: place, onHistory: {}, onDetail: {}, onSchedule: {}, onRemove: {})
    }
}
