import SwiftUI
import SwiftData

/// What to edit: one photo or a whole memory.
struct MemoryEditTarget: Identifiable {
    let id = UUID()
    let memories: [PhotoMemory]
}

/// Changes the place and the day of one or more saved photos.
struct EditMemorySheet: View {
    let memories: [PhotoMemory]

    @Environment(\.dismiss) private var dismiss
    @Environment(PlaceStore.self) private var store
    @Query private var visits: [VisitedPlace]
    @Query private var saved: [SavedPlace]

    @State private var subject: MemorySubject
    @State private var day: Date
    @State private var sameDay: Bool

    /// The days the photos were taken on.
    private let days: [Date]

    init(memories: [PhotoMemory]) {
        self.memories = memories
        let days = Set(memories.map(\.day)).sorted()
        self.days = days
        _subject = State(initialValue: memories.first?.subject ?? .city)
        _day = State(initialValue: days.first ?? Calendar.current.startOfDay(for: .now))
        _sameDay = State(initialValue: days.count <= 1)
    }

    /// The photos were taken on different days.
    private var spansDays: Bool { days.count > 1 }

    var body: some View {
        NavigationStack {
            List {
                Group {
                    Section {
                        ScrollView(.horizontal) {
                            HStack(spacing: 8) {
                                ForEach(memories.prefix(12)) { memory in
                                    MemoryPhoto(fileName: memory.fileName)
                                        .frame(width: 64, height: 64)
                                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .scrollIndicators(.hidden)
                        .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(PhotoMemory.countLabel(memories.count))
                    }

                    Section(String(localized: "Dove")) {
                        NavigationLink {
                            MemorySubjectPicker(
                                selection: $subject,
                                suggestions: MemorySuggester.suggestions(
                                    coordinate: nil, day: day, store: store, visits: visits, saved: saved
                                )
                            )
                        } label: {
                            MemorySubjectRow(subject: subject)
                        }
                    }

                    Section {
                        if spansDays {
                            Toggle(String(localized: "Metti tutte nello stesso giorno"), isOn: $sameDay)
                                .tint(Theme.accent)
                        }
                        if sameDay {
                            DatePicker(
                                String(localized: "Giorno"),
                                selection: Binding(get: { day }, set: { day = Calendar.current.startOfDay(for: $0) }),
                                in: ...Date.now,
                                displayedComponents: .date
                            )
                            .tint(Theme.accent)
                            .environment(\.locale, AppLanguage.locale)
                        }
                    } header: {
                        Text(String(localized: "Quando"))
                    } footer: {
                        if spansDays && !sameDay {
                            Text(String(localized: "Le foto sono di \(days.count) giorni diversi e restano ognuna nel suo giorno."))
                        }
                    }
                }
                .listRowBackground(Theme.raised)
            }
            .themedList()
            .listStyle(.insetGrouped)
            .navigationTitle(memories.count == 1 ? String(localized: "Modifica foto") : String(localized: "Modifica ricordo"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Annulla")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Salva")) {
                        MemoryActions.move(memories, to: subject, day: sameDay ? day : nil)
                        dismiss()
                    }
                }
            }
        }
    }
}
