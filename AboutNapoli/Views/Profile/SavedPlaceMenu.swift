import SwiftUI

/// Il menu ••• accanto a ogni posto salvato: storia, mappa, calendario, indicazioni, rimuovi.
struct SavedPlaceMenu: View {
    let place: Place
    var isScheduled: Bool = false
    var onHistory: () -> Void
    var onDetail: () -> Void
    var onSchedule: () -> Void
    var onUnschedule: (() -> Void)? = nil
    var onRemove: () -> Void

    var body: some View {
        Menu {
            Section {
                Button(String(localized: "La storia del posto"), systemImage: "book.fill", action: onHistory)
                Button(String(localized: "Mappa e indicazioni"), systemImage: "map.fill", action: onDetail)
            }
            Section {
                Button(isScheduled ? String(localized: "Cambia data") : String(localized: "Scegli quando andarci"), systemImage: "calendar.badge.plus", action: onSchedule)
                if let onUnschedule {
                    Button(String(localized: "Togli dal calendario"), systemImage: "calendar.badge.minus", action: onUnschedule)
                }
                Button(String(localized: "Portami lì a piedi"), systemImage: "figure.walk") {
                    MapsLauncher.openDirections(to: place, mode: .walking)
                }
            }
            Button(String(localized: "Rimuovi dai salvati"), systemImage: "trash", role: .destructive, action: onRemove)
        } label: {
            Image(systemName: "ellipsis")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.secondaryText)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
                .contentShape(Rectangle())
        }
        .accessibilityLabel(String(localized: "Opzioni per \(place.title)"))
    }
}

#Preview {
    if let place = PreviewData.store.places.first {
        SavedPlaceMenu(place: place, onHistory: {}, onDetail: {}, onSchedule: {}, onRemove: {})
    }
}
