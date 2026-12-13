import SwiftUI
import SwiftData

/// "I tuoi ricordi" on the place's page: the photos you added here, or the invitation to add some.
struct PlaceMemoriesSection: View {
    let place: Place

    @Query private var memories: [PhotoMemory]
    @State private var showsPicker = false

    init(place: Place) {
        self.place = place
        let id = place.id
        _memories = Query(
            filter: #Predicate<PhotoMemory> { $0.placeID == id },
            sort: [SortDescriptor(\PhotoMemory.takenAt, order: .reverse)]
        )
    }

    /// The album with all the photos of this place.
    private var album: AppRoute { .memories(MemoryAlbumKey(subject: .place(place.id))) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                DetailSectionTitle(text: String(localized: "I tuoi ricordi"))
                Spacer()
                if !memories.isEmpty {
                    NavigationLink(value: album) {
                        Text(String(localized: "Vedi tutte"))
                            .font(.subheadline.weight(.semibold))
                    }
                    .tint(Theme.accent)
                }
            }

            if memories.isEmpty {
                invite
            } else {
                strip
            }
        }
        .addMemoryFlow(isPresented: $showsPicker, preset: MemoryPreset(subject: .place(place.id)))
    }

    /// No photos yet: a card that opens the photo picker.
    private var invite: some View {
        Button {
            showsPicker = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "photo.badge.plus")
                    .font(.title3)
                    .foregroundStyle(Theme.accent)
                    .frame(width: 44, height: 44)
                    .background(Theme.accentSoft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "Aggiungi le tue foto"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(String(localized: "Restano solo su questo iPhone, nei Ricordi."))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .cardBackground()
            .contentShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    /// The latest photos in a row, after the "+" button.
    private var strip: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                Button {
                    showsPicker = true
                } label: {
                    Image(systemName: "plus")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .frame(width: 92, height: 92)
                        .background(Theme.accentSoft, in: RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "Aggiungi foto"))

                ForEach(memories.prefix(12)) { memory in
                    NavigationLink(value: album) {
                        MemoryPhoto(fileName: memory.fileName)
                            .frame(width: 92, height: 92)
                            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(String(localized: "Foto del \(DateFormatting.longDay(memory.takenAt))"))
                }
            }
        }
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
    }
}
