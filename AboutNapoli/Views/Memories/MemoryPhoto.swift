import SwiftUI

/// The thumbnail of a memory photo: it fills the space it is given, with a grey background while loading.
struct MemoryPhoto: View {
    let fileName: String
    @State private var image: UIImage?

    init(fileName: String) {
        self.fileName = fileName
        _image = State(initialValue: MemoryImages.cached(fileName, thumbnail: true))
    }

    var body: some View {
        Rectangle()
            .fill(Color(uiColor: .secondarySystemFill))
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .transition(.opacity)
                }
            }
            .clipped()
            .task(id: fileName) {
                guard image == nil else { return }
                let loaded = await MemoryImages.thumbnail(fileName)
                withAnimation(.easeOut(duration: 0.2)) { image = loaded }
            }
    }
}

/// The cover of a memory: one photo, two side by side, or one large and two small.
struct MemoryMosaic: View {
    let memories: [PhotoMemory]
    var spacing: CGFloat = 2

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            switch memories.count {
            case 0:
                Color(uiColor: .secondarySystemFill)
            case 1:
                MemoryPhoto(fileName: memories[0].fileName)
            case 2:
                HStack(spacing: spacing) {
                    ForEach(memories.prefix(2)) { memory in
                        MemoryPhoto(fileName: memory.fileName)
                            .frame(width: (width - spacing) / 2, height: height)
                    }
                }
            default:
                HStack(spacing: spacing) {
                    MemoryPhoto(fileName: memories[0].fileName)
                        .frame(width: (width - spacing) * 2 / 3, height: height)
                    VStack(spacing: spacing) {
                        ForEach(memories[1...2]) { memory in
                            MemoryPhoto(fileName: memory.fileName)
                                .frame(width: (width - spacing) / 3, height: (height - spacing) / 2)
                        }
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }
}

/// The "where" row: a place with its thumbnail, a tour or "In giro per Napoli".
struct MemorySubjectRow: View {
    let subject: MemorySubject
    var detail: String? = nil

    @Environment(PlaceStore.self) private var store

    var body: some View {
        HStack(spacing: 12) {
            icon
            VStack(alignment: .leading, spacing: 2) {
                Text(subject.title(in: store))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                if let detail {
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// The place's thumbnail, or a symbol for tours and the city.
    @ViewBuilder
    private var icon: some View {
        switch subject {
        case .place(let id):
            if let place = store.place(id: id) {
                PlaceThumbnail(place: place, size: 40)
            } else {
                symbol("mappin.slash", color: .secondary, background: Color(uiColor: .secondarySystemFill))
            }
        case .itinerary:
            symbol("figure.walk", color: Theme.accent, background: Theme.accentSoft)
        case .city:
            symbol("building.2", color: .secondary, background: Color(uiColor: .secondarySystemFill))
        }
    }

    /// A symbol on a rounded square, the size of a thumbnail.
    private func symbol(_ name: String, color: Color, background: Color) -> some View {
        Image(systemName: name)
            .font(.body.weight(.semibold))
            .foregroundStyle(color)
            .frame(width: 40, height: 40)
            .background(background, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .accessibilityHidden(true)
    }
}
