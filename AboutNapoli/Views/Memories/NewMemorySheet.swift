import SwiftUI
import SwiftData
import PhotosUI
import CoreLocation

/// "Nuovo ricordo": while the photos are copied into the app, choose where and when.
/// The place is already proposed (from where the photos were shot, from the visits or from that day's calendar)
/// and the day is the day they were shot. If you cancel, the copies are deleted.
struct NewMemorySheet: View {
    let session: MemoryImportSession
    var onSaved: ((MemoryAlbumKey, Int) -> Void)?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(PlaceStore.self) private var store
    @Query private var visits: [VisitedPlace]
    @Query private var saved: [SavedPlace]

    /// The state of each chosen photo while it is copied.
    private enum Slot: Hashable {
        case loading
        case done(MemoryFiles.Imported)
        case failed
    }

    @State private var slots: [Slot]
    @State private var subject: MemorySubject
    @State private var subjectChosen: Bool
    @State private var day: Date
    @State private var dayChosen: Bool
    @State private var useOwnDates: Bool
    @State private var didSave = false

    init(session: MemoryImportSession, onSaved: ((MemoryAlbumKey, Int) -> Void)? = nil) {
        self.session = session
        self.onSaved = onSaved
        _slots = State(initialValue: Array(repeating: .loading, count: session.items.count))
        _subject = State(initialValue: session.preset.subject ?? .city)
        _subjectChosen = State(initialValue: session.preset.subject != nil)
        _day = State(initialValue: Calendar.current.startOfDay(for: session.preset.day ?? .now))
        _dayChosen = State(initialValue: session.preset.day != nil)
        _useOwnDates = State(initialValue: session.preset.day == nil)
    }

    // MARK: - Data

    /// The photos copied so far.
    private var imports: [MemoryFiles.Imported] {
        slots.compactMap { slot in
            if case .done(let item) = slot { return item }
            return nil
        }
    }

    private var isLoading: Bool { slots.contains(.loading) }
    private var failedCount: Int { slots.filter { $0 == .failed }.count }

    /// The days the photos were shot on.
    private var shotDays: [Date] {
        Set(imports.compactMap(\.takenAt).map { Calendar.current.startOfDay(for: $0) }).sorted()
    }

    private var spansDays: Bool { shotDays.count > 1 }
    private var keepsOwnDates: Bool { spansDays && useOwnDates }

    /// The places proposed for these photos.
    private var suggestions: [MemorySuggestion] {
        MemorySuggester.suggestions(
            coordinate: imports.lazy.compactMap(\.coordinate).first,
            day: keepsOwnDates ? shotDays.first : day,
            store: store,
            visits: visits,
            saved: saved
        )
    }

    /// Why that place is proposed, until the person picks another one.
    private var suggestionReason: String? {
        guard !subjectChosen, let first = suggestions.first, first.subject == subject else { return nil }
        return first.reason
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            List {
                Group {
                    Section {
                        photoStrip
                    } footer: {
                        Text(stripFooter)
                    }

                    Section {
                        NavigationLink {
                            MemorySubjectPicker(
                                selection: Binding(get: { subject }, set: { subject = $0; subjectChosen = true }),
                                suggestions: suggestions
                            )
                        } label: {
                            MemorySubjectRow(subject: subject, detail: suggestionReason)
                        }
                    } header: {
                        Text(String(localized: "Dove"))
                    }

                    Section {
                        if spansDays {
                            Toggle(String(localized: "Usa la data di ogni foto"), isOn: $useOwnDates)
                                .tint(Theme.accent)
                        }
                        if !keepsOwnDates {
                            DatePicker(
                                String(localized: "Giorno"),
                                selection: Binding(get: { day }, set: { day = Calendar.current.startOfDay(for: $0); dayChosen = true }),
                                in: ...Date.now,
                                displayedComponents: .date
                            )
                            .tint(Theme.accent)
                            .environment(\.locale, AppLanguage.locale)
                        }
                    } header: {
                        Text(String(localized: "Quando"))
                    } footer: {
                        Text(whenFooter)
                    }
                }
                .listRowBackground(Theme.raised)
            }
            .themedList()
            .listStyle(.insetGrouped)
            .navigationTitle(String(localized: "Nuovo ricordo"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Annulla")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Aggiungi")) { save() }
                        .disabled(isLoading || imports.isEmpty)
                }
            }
        }
        .task { await load() }
        .onDisappear {
            // Closed without saving (also by dragging the sheet down): delete the copies.
            if !didSave { MemoryActions.discard(imports) }
        }
    }

    /// One square per photo: loading, copied or failed.
    private var photoStrip: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(slots.indices, id: \.self) { index in
                    slotView(slots[index])
                        .frame(width: 76, height: 76)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
            .padding(.vertical, 4)
        }
        .scrollIndicators(.hidden)
        .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isLoading ? String(localized: "Sto copiando le foto") : String(localized: "\(imports.count) foto"))
    }

    /// One photo square: spinner, photo or warning.
    @ViewBuilder
    private func slotView(_ slot: Slot) -> some View {
        switch slot {
        case .loading:
            Rectangle()
                .fill(Color(uiColor: .secondarySystemFill))
                .overlay { ProgressView() }
        case .done(let item):
            MemoryPhoto(fileName: item.fileName)
        case .failed:
            Rectangle()
                .fill(Color(uiColor: .secondarySystemFill))
                .overlay {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundStyle(.secondary)
                }
        }
    }

    /// "Sto copiando le 3 foto…", the failures, or the number of photos.
    private var stripFooter: String {
        let total = session.items.count
        if isLoading {
            return String(localized: "Sto copiando \(total == 1 ? String(localized: "la foto") : String(localized: "le \(total) foto")) in About Napoli…")
        }
        if failedCount > 0 {
            return failedCount == 1
                ? String(localized: "Una foto non si è potuta aprire: le altre ci sono.")
                : String(localized: "\(failedCount) foto non si sono potute aprire: le altre ci sono.")
        }
        return PhotoMemory.countLabel(imports.count)
    }

    /// The privacy note, plus how the days are used when the photos span several.
    private var whenFooter: String {
        let privacy = String(localized: "Le foto vengono copiate in About Napoli e restano solo su questo iPhone. Gli originali restano in Foto.")
        if keepsOwnDates {
            return String(localized: "Le foto sono di \(shotDays.count) giorni diversi: ognuna va nel giorno in cui l'hai scattata. \(privacy)")
        }
        return privacy
    }

    // MARK: - Actions

    /// Copies the photos one by one, updating the strip and the proposals as they arrive.
    private func load() async {
        for (index, item) in session.items.enumerated() {
            var result: Slot = .failed
            if let data = try? await item.loadTransferable(type: Data.self),
               let imported = try? await Task.detached(priority: .userInitiated, operation: { try MemoryFiles.importPhoto(data) }).value {
                if Task.isCancelled {
                    // The sheet was closed while copying.
                    MemoryFiles.delete(imported.fileName)
                    return
                }
                result = .done(imported)
            }
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.2)) { slots[index] = result }
            applyDefaults()
        }
    }

    /// Until the person chooses, day and place follow the photos.
    private func applyDefaults() {
        if !dayChosen, let first = shotDays.first {
            day = first
        }
        if !subjectChosen {
            subject = suggestions.first?.subject ?? .city
        }
    }

    /// Saves the memory and tells who opened the sheet.
    private func save() {
        let items = imports
        guard !items.isEmpty else { return }
        didSave = true
        let targetDay: Date? = keepsOwnDates ? nil : day
        let memories = MemoryActions.add(items, subject: subject, day: targetDay, context: context)
        let albumDay = targetDay ?? memories.first.map(\.day)
        onSaved?(MemoryAlbumKey(subject: subject, day: keepsOwnDates ? nil : albumDay), memories.count)
        dismiss()
    }
}
