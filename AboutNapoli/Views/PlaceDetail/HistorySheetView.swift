import SwiftUI

/// "La storia del posto": opens from the saved places' menu.
struct HistorySheetView: View {
    let place: Place
    /// Opens the place's detail page once the sheet is closed.
    let onOpenDetail: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 14) {
                        PlaceThumbnail(place: place, size: 56)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(place.title)
                                .font(.title3.bold())
                                .foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("\(place.category.name) · \(place.zone.name)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    DetailSectionTitle(text: String(localized: "La storia"))

                    Text(place.history)
                        .font(.body)
                        .foregroundStyle(.primary)
                        .lineSpacing(5)
                        .fixedSize(horizontal: false, vertical: true)

                    // Pulcì with the scroll: he tells you about the place.
                    PulciTipView(text: place.summary, pose: .story, mascotSize: 48)

                    Button {
                        dismiss()
                        onOpenDetail()
                    } label: {
                        Label(String(localized: "Vedi mappa e indicazioni"), systemImage: "map.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .prominentActionStyle()
                    .controlSize(.large)
                    .padding(.top, 4)
                }
                .padding(.horizontal, Theme.screenMargin)
                .padding(.vertical, 8)
            }
            .background(Theme.background)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    CloseButton { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

#Preview {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            if let place = PreviewData.store.places.first {
                HistorySheetView(place: place, onOpenDetail: {})
            }
        }
}
