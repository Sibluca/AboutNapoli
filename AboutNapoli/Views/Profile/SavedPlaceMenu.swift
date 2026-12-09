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
                Button("La storia del posto", systemImage: "book.fill", action: onHistory)
                Button("Mappa e indicazioni", systemImage: "map.fill", action: onDetail)
            }
            Section {
                Button(isScheduled ? "Cambia data" : "Scegli quando andarci", systemImage: "calendar.badge.plus", action: onSchedule)
                if let onUnschedule {
                    Button("Togli dal calendario", systemImage: "calendar.badge.minus", action: onUnschedule)
                }
                Button("Portami lì a piedi", systemImage: "figure.walk") {
                    MapsLauncher.openDirections(to: place, mode: .walking)
                }
            }
            Button("Rimuovi dai salvati", systemImage: "trash", role: .destructive, action: onRemove)
        } label: {
            Image(systemName: "ellipsis")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.secondaryText)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Opzioni per \(place.title)")
    }
}

#Preview {
    if let place = PreviewData.store.places.first {
        SavedPlaceMenu(place: place, onHistory: {}, onDetail: {}, onSchedule: {}, onRemove: {})
    }
}
