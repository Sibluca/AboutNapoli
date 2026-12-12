import SwiftUI
import SwiftData

/// Le foto di un ricordo, in griglia come in Foto. Toccandone una si apre a tutto schermo.
/// Se il ricordo è di un posto, in cima c'è il collegamento alla sua scheda.
struct MemoryAlbumView: View {
    let key: MemoryAlbumKey

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(PlaceStore.self) private var store
    @Query(sort: [SortDescriptor(\PhotoMemory.takenAt), SortDescriptor(\PhotoMemory.addedAt)]) private var all: [PhotoMemory]

    @Namespace private var photoZoom
    @State private var viewerStart: ViewerStart?
    @State private var editing: MemoryEditTarget?
    @State private var showsPicker = false
    @State private var pendingDelete: PhotoMemory?
    @State private var confirmsDeleteAll = false

    struct ViewerStart: Identifiable {
        let id: UUID
    }

    private var memories: [PhotoMemory] { all.filter(key.contains) }
    private var title: String { key.subject.title(in: store) }

    private var daySections: [(day: Date, memories: [PhotoMemory])] {
        Dictionary(grouping: memories, by: \.day)
            .map { (day: $0.key, memories: $0.value) }
            .sorted { $0.day > $1.day }
    }

    private var summary: String {
        let count = memories.count == 1 ? String(localized: "1 foto") : String(localized: "\(memories.count) foto")
        if let day = key.day { return "\(DateFormatting.longDay(day)) · \(count)" }
        let days = daySections.count
        return days == 1 ? count : String(localized: "\(count) in \(days) giorni")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                    .padding(.horizontal, Theme.screenMargin)

                if key.day != nil || daySections.count <= 1 {
                    grid(memories)
                } else {
                    ForEach(daySections, id: \.day) { section in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(DateFormatting.longDay(section.day))
                                .font(.headline)
                                .padding(.horizontal, Theme.screenMargin)
                                .accessibilityAddTraits(.isHeader)
                            grid(section.memories)
                        }
                    }
                }
            }
            .padding(.top, 4)
            .padding(.bottom, 32)
        }
        .background(Theme.background)
        .overlay {
            if memories.isEmpty {
                ContentUnavailableView(String(localized: "Nessuna foto"), systemImage: "photo", description: Text("Le foto di questo ricordo non ci sono più."))
            }
        }
        // Come nella scheda del posto: barra vuota e nome intero nella pagina (i nomi lunghi non entrano nel titolo grande).
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: memories.isEmpty) { _, empty in
            // Ricordo svuotato (eliminato o spostato): si torna indietro, a meno che sia aperta una foto.
            if empty && viewerStart == nil { dismiss() }
        }
        .onChange(of: viewerStart == nil) { _, closed in
            if closed && memories.isEmpty { dismiss() }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showsPicker = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel(String(localized: "Aggiungi foto a questo ricordo"))
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button(String(localized: "Modifica posto e giorno"), systemImage: "pencil") {
                        editing = MemoryEditTarget(memories: memories)
                    }
                    Button(String(localized: "Elimina il ricordo"), systemImage: "trash", role: .destructive) {
                        confirmsDeleteAll = true
                    }
                } label: {
                    Image(systemName: "ellipsis")
                }
                .accessibilityLabel(String(localized: "Altre azioni"))
                .disabled(memories.isEmpty)
            }
        }
        .addMemoryFlow(isPresented: $showsPicker, preset: MemoryPreset(subject: key.subject, day: key.day))
        .fullScreenCover(item: $viewerStart) { start in
            MemoryViewer(key: key, startID: start.id)
                .zoomTransition(sourceID: start.id, in: photoZoom)
        }
        .sheet(item: $editing) { target in
            EditMemorySheet(memories: target.memories)
        }
        .confirmationDialog(
            String(localized: "Eliminare la foto?"),
            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
            titleVisibility: .visible,
            presenting: pendingDelete
        ) { memory in
            Button(String(localized: "Elimina foto"), role: .destructive) {
                withAnimation { MemoryActions.delete([memory], context: context) }
            }
        } message: { _ in
            Text(String(localized: "Sparisce da About Napoli. Se è anche in Foto, lì resta."))
        }
        .confirmationDialog(String(localized: "Eliminare il ricordo?"), isPresented: $confirmsDeleteAll, titleVisibility: .visible) {
            Button(memories.count == 1 ? String(localized: "Elimina 1 foto") : String(localized: "Elimina \(memories.count) foto"), role: .destructive) {
                MemoryActions.delete(memories, context: context)
            }
        } message: {
            Text(String(localized: "Le foto spariscono da About Napoli. Quelle in Foto restano."))
        }
    }

    // MARK: - Parti

    @ViewBuilder
    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title.bold())
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(summary)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if case .place(let id) = key.subject, let place = store.place(id: id) {
                NavigationLink(value: AppRoute.place(id: id)) {
                    HStack(spacing: 12) {
                        PlaceThumbnail(place: place, size: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(String(localized: "Scheda del posto"))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(place.subtitle)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 8)
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .padding(12)
                    .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous))
                    .contentShape(RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func grid(_ items: [PhotoMemory]) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 3), spacing: 2) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, memory in
                Button {
                    viewerStart = ViewerStart(id: memory.id)
                } label: {
                    Color.clear
                        .aspectRatio(1, contentMode: .fit)
                        .overlay { MemoryPhoto(fileName: memory.fileName) }
                        .clipped()
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .zoomTransitionSource(id: memory.id, in: photoZoom)
                .contextMenu {
                    ShareLink(item: MemoryFiles.url(for: memory.fileName)) {
                        Label(String(localized: "Condividi"), systemImage: "square.and.arrow.up")
                    }
                    Button(String(localized: "Modifica posto e giorno"), systemImage: "pencil") {
                        editing = MemoryEditTarget(memories: [memory])
                    }
                    Button(String(localized: "Elimina"), systemImage: "trash", role: .destructive) {
                        pendingDelete = memory
                    }
                }
                .accessibilityLabel(String(localized: "Foto \(index + 1) di \(items.count)"))
                .accessibilityHint(String(localized: "Apre la foto a tutto schermo"))
            }
        }
    }
}
