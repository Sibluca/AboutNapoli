import SwiftUI
import SwiftData

/// The Ricordi tab: the photos of your outings, by date (one place on one day) or by place.
/// The photos stay only on the phone: from the ••• menu you save a copy in Files and take it back (`MemoryBackup`).
/// At the top, the recently visited places that have no photos yet.
struct MemoriesTab: View {
    @Environment(AppNavigation.self) private var navigation
    @Environment(PlaceStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.modelContext) private var context
    @Query(sort: [SortDescriptor(\PhotoMemory.takenAt), SortDescriptor(\PhotoMemory.addedAt)]) private var memories: [PhotoMemory]
    @Query(sort: \VisitedPlace.visitedAt, order: .reverse) private var visits: [VisitedPlace]

    @Namespace private var zoom
    @AppStorage("memoriesGrouping") private var grouping: Grouping = .date
    @State private var showsPicker = false
    @State private var preset = MemoryPreset()
    @State private var backup: MemoriesFolder?
    @State private var showsExporter = false
    @State private var showsImporter = false
    @State private var isRestoring = false
    @State private var backupMessage: BackupMessage?

    /// An alert after saving or restoring a copy.
    private struct BackupMessage: Identifiable {
        let id = UUID()
        let title: String
        let text: String
    }

    /// How the memories are grouped.
    enum Grouping: String, CaseIterable, Identifiable {
        case date, place
        var id: String { rawValue }
        var title: String {
            switch self {
            case .date: String(localized: "Per data")
            case .place: String(localized: "Per posto")
            }
        }
    }

    /// A memory in the grid: its photos in shot order.
    private struct Album: Identifiable {
        let key: MemoryAlbumKey
        let memories: [PhotoMemory]
        var id: MemoryAlbumKey { key }
        var latest: Date { memories.last?.takenAt ?? .distantPast }
    }

    /// The memories of one month, for the "Per data" list.
    private struct MonthSection: Identifiable {
        let month: Date
        let albums: [Album]
        var id: Date { month }
    }

    // MARK: - Data

    /// One album per subject and day, the latest first.
    private var albumsByDay: [Album] {
        Dictionary(grouping: memories) { MemoryAlbumKey(subject: $0.subject, day: $0.day) }
            .map { Album(key: $0.key, memories: $0.value) }
            .sorted { $0.latest > $1.latest }
    }

    /// The albums by day, grouped by month.
    private var monthSections: [MonthSection] {
        let calendar = Calendar.current
        return Dictionary(grouping: albumsByDay) { album in
            calendar.dateInterval(of: .month, for: album.key.day ?? album.latest)?.start ?? album.latest
        }
        .map { MonthSection(month: $0.key, albums: $0.value.sorted { $0.latest > $1.latest }) }
        .sorted { $0.month > $1.month }
    }

    /// One album per subject, the latest first.
    private var albumsByPlace: [Album] {
        Dictionary(grouping: memories) { MemoryAlbumKey(subject: $0.subject) }
            .map { Album(key: $0.key, memories: $0.value) }
            .sorted { $0.latest > $1.latest }
    }

    /// Places visited in the last 30 days that have no photos yet (at most 3).
    private var toRemember: [VisitedPlace] {
        let withPhotos = Set(memories.compactMap(\.placeID))
        let limit = Calendar.current.date(byAdding: .day, value: -30, to: .now) ?? .distantPast
        return Array(
            visits
                .filter { $0.visitedAt >= limit && !withPhotos.contains($0.placeID) && store.place(id: $0.placeID) != nil }
                .prefix(3)
        )
    }

    // MARK: - Body

    var body: some View {
        @Bindable var navigation = navigation
        NavigationStack(path: $navigation.memoriesPath) {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    if memories.isEmpty {
                        emptyState
                        if !toRemember.isEmpty { rememberSection }
                    } else {
                        if !toRemember.isEmpty { rememberSection }
                        albumsSection
                    }
                }
                .padding(.horizontal, Theme.screenMargin)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .background(Theme.background)
            .navigationTitle(String(localized: "Ricordi"))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    backupMenu
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        addPhotos()
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel(String(localized: "Aggiungi foto"))
                }
            }
            .fileExporter(
                isPresented: $showsExporter,
                document: backup,
                contentType: .folder,
                defaultFilename: String(localized: "Ricordi About Napoli")
            ) { result in
                backup = nil
                if case .failure(let error) = result {
                    backupMessage = BackupMessage(title: String(localized: "Copia non salvata"), text: error.localizedDescription)
                }
            }
            .fileImporter(isPresented: $showsImporter, allowedContentTypes: [.folder]) { result in
                switch result {
                case .success(let url): restore(from: url)
                case .failure(let error):
                    backupMessage = BackupMessage(title: String(localized: "Copia non letta"), text: error.localizedDescription)
                }
            }
            .alert(item: $backupMessage) { message in
                Alert(title: Text(message.title), message: Text(message.text))
            }
            .addMemoryFlow(isPresented: $showsPicker, preset: preset) { key, _ in
                navigation.memoriesPath.append(.memories(key))
            }
            .appDestinations(zoom: zoom)
        }
    }

    // MARK: - Copy in Files

    /// "Salva una copia in File" and "Riprendi da una copia": the photos are only on this iPhone.
    private var backupMenu: some View {
        Menu {
            Section(String(localized: "Le foto sono solo su questo iPhone: se cancelli l'app si perdono. Tienine una copia.")) {
                Button(String(localized: "Salva una copia in File"), systemImage: "folder.badge.plus") {
                    exportCopy()
                }
                .disabled(memories.isEmpty)
                Button(String(localized: "Riprendi da una copia"), systemImage: "arrow.down.doc") {
                    showsImporter = true
                }
                .disabled(isRestoring)
            }
        } label: {
            if isRestoring {
                ProgressView()
            } else {
                Image(systemName: "ellipsis")
            }
        }
        .accessibilityLabel(String(localized: "Copia dei ricordi"))
    }

    /// Prepares the folder and opens the system exporter.
    private func exportCopy() {
        do {
            backup = MemoriesFolder(wrapper: try MemoryBackup.folder(for: memories) { $0.subject.title(in: store) })
            showsExporter = true
        } catch {
            backupMessage = BackupMessage(title: String(localized: "Copia non preparata"), text: error.localizedDescription)
        }
    }

    /// Takes the memories back from a folder saved earlier. Those already in the app stay as they are.
    private func restore(from folder: URL) {
        let existing = Set(memories.map(\.id))
        isRestoring = true
        Task {
            let result = await Task.detached(priority: .userInitiated) { () -> Result<[(entry: MemoryBackup.Entry, fileName: String)], Error> in
                let access = folder.startAccessingSecurityScopedResource()
                defer { if access { folder.stopAccessingSecurityScopedResource() } }
                return Result { try MemoryBackup.read(from: folder, skipping: existing) }
            }.value
            isRestoring = false
            switch result {
            case .success(let restored):
                MemoryBackup.insert(restored, into: context)
                backupMessage = BackupMessage(
                    title: restored.isEmpty ? String(localized: "Niente di nuovo") : String(localized: "Ricordi ripresi"),
                    text: restored.isEmpty
                        ? String(localized: "Tutte le foto di questa copia sono già nei tuoi Ricordi.")
                        : (restored.count == 1 ? String(localized: "Ho rimesso 1 foto nei tuoi Ricordi.") : String(localized: "Ho rimesso \(restored.count) foto nei tuoi Ricordi."))
                )
            case .failure(let error):
                backupMessage = BackupMessage(title: String(localized: "Copia non letta"), text: error.localizedDescription)
            }
        }
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 14) {
            // Pulcì with the gulf behind him: the photos of your outings in Naples.
            PulciMascot(pose: .napoli)
                .frame(width: 220, height: 204)
                .accessibilityHidden(true)
            Text(String(localized: "Le tue uscite in foto"))
                .font(.title2.bold())
                .multilineTextAlignment(.center)
            Text(String(localized: "Aggiungi le foto dei posti che visiti: le metto in ordine io, per posto e per giorno."))
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                addPhotos()
            } label: {
                Label(String(localized: "Aggiungi foto"), systemImage: "photo.badge.plus")
                    .font(.headline)
                    .padding(.horizontal, 8)
            }
            .prominentActionStyle()
            .controlSize(.large)
            .padding(.top, 6)
            Label(String(localized: "Restano solo su questo iPhone"), systemImage: "lock")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 24)
    }

    // MARK: - To remember

    /// "Da ricordare": recent visits without photos, with "Aggiungi".
    private var rememberSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "Da ricordare"))
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(toRemember) { visit in
                    if let place = store.place(id: visit.placeID) {
                        rememberRow(place: place, visit: visit)
                        if visit.id != toRemember.last?.id {
                            Divider().padding(.leading, typeSize.isAccessibilitySize ? 0 : 56)
                        }
                    }
                }
            }
            .padding(.horizontal, 14)
            .cardBackground()
        }
    }

    /// A recent visit with its "Aggiungi" button (in a column with large text).
    private func rememberRow(place: Place, visit: VisitedPlace) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            HStack(spacing: 12) {
                PlaceThumbnail(place: place, size: 44)
                VStack(alignment: .leading, spacing: 3) {
                    Text(place.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                    Label(String(localized: "Visitato \(DateFormatting.relativeDay(visit.visitedAt))"), systemImage: "checkmark.seal.fill")
                        .font(.footnote)
                        .foregroundStyle(Theme.visited)
                }
            }
            if !typeSize.isAccessibilitySize { Spacer(minLength: 8) }
            Button(String(localized: "Aggiungi")) {
                preset = MemoryPreset(subject: .place(place.id), day: Calendar.current.startOfDay(for: visit.visitedAt))
                showsPicker = true
            }
            .font(.subheadline.weight(.semibold))
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .tint(Theme.accent)
            .accessibilityLabel(String(localized: "Aggiungi foto di \(place.title)"))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 10)
    }

    // MARK: - Memories

    /// The "Per data | Per posto" picker and the albums.
    private var albumsSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            Picker(String(localized: "Raggruppa"), selection: $grouping) {
                ForEach(Grouping.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.segmented)

            switch grouping {
            case .date:
                ForEach(monthSections) { section in
                    VStack(alignment: .leading, spacing: 14) {
                        Text(DateFormatting.monthTitle(section.month))
                            .font(.title2.bold())
                            .accessibilityAddTraits(.isHeader)
                        ForEach(section.albums) { album in
                            NavigationLink(value: AppRoute.memories(album.key)) {
                                AlbumCard(
                                    title: album.key.subject.title(in: store),
                                    detail: album.key.day.map(DateFormatting.longDay) ?? "",
                                    memories: album.memories
                                )
                            }
                            .buttonStyle(PressableStyle())
                        }
                    }
                    .padding(.top, 4)
                }
            case .place:
                // With accessibility text sizes a single column, so the names are not cut.
                let columns = Array(repeating: GridItem(.flexible(), spacing: 14), count: typeSize.isAccessibilitySize ? 1 : 2)
                LazyVGrid(columns: columns, spacing: 20) {
                    ForEach(albumsByPlace) { album in
                        NavigationLink(value: AppRoute.memories(album.key)) {
                            PlaceTile(title: album.key.subject.title(in: store), memories: album.memories)
                        }
                        .buttonStyle(PressableStyle())
                    }
                }
            }
        }
    }

    /// Opens the photo picker with nothing preset.
    private func addPhotos() {
        preset = MemoryPreset()
        showsPicker = true
    }
}

/// A memory in the list by date: mosaic cover, place name, day and number of photos.
private struct AlbumCard: View {
    let title: String
    let detail: String
    let memories: [PhotoMemory]

    private var countText: String { PhotoMemory.countLabel(memories.count) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            MemoryMosaic(memories: Array(memories.prefix(3)))
                .frame(height: 210)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                Text([detail, countText].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
        }
        .background(Theme.raised)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(detail), \(countText)")
    }
}

/// A place in the grid by place: the latest photo, the name and how many photos.
private struct PlaceTile: View {
    let title: String
    let memories: [PhotoMemory]

    @Environment(\.dynamicTypeSize) private var typeSize

    private var countText: String { PhotoMemory.countLabel(memories.count) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Color.clear
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    if let cover = memories.last {
                        MemoryPhoto(fileName: cover.fileName)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                Text(countText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(countText)")
    }
}

#Preview {
    MemoriesTab()
        .previewEnvironment()
}
