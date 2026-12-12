import SwiftUI
import SwiftData

/// "Quando ci vai?" in un foglio, con "Annulla" in alto.
struct ScheduleSheetView: View {
    @Bindable var savedPlace: SavedPlace
    let place: Place
    /// Giorno proposto (per esempio quello dell'uscita da spostare); se manca, domani.
    var initialDay: Date? = nil
    var onScheduled: (Date) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScheduleForm(savedPlace: savedPlace, place: place, initialDay: initialDay) { date in
                onScheduled(date)
                dismiss()
            }
            .background(Theme.background)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Annulla")) { dismiss() }
                }
            }
        }
    }
}

/// Scegli giorno e fascia oraria per andare in un posto salvato.
/// Lo mette nel calendario dell'app, programma il promemoria del giorno prima e, se attivo, lo aggiunge all'iPhone.
struct ScheduleForm: View {
    @Bindable var savedPlace: SavedPlace
    let place: Place
    var initialDay: Date? = nil
    var onFinish: (Date) -> Void

    @Environment(PhoneCalendar.self) private var phone
    @Environment(\.dynamicTypeSize) private var typeSize

    @State private var day: Date
    @State private var slot: TimeSlot = .pomeriggio
    @State private var showsCalendar = false
    @State private var isSaving = false

    private static var today: Date { Calendar.current.startOfDay(for: .now) }

    /// Oggi + i 3 giorni successivi, come scorciatoie.
    private let quickDays: [Date] = {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        return (0..<4).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
    }()

    init(savedPlace: SavedPlace, place: Place, initialDay: Date? = nil, onFinish: @escaping (Date) -> Void) {
        self.savedPlace = savedPlace
        self.place = place
        self.initialDay = initialDay
        self.onFinish = onFinish
        let calendar = Calendar.current
        let start = initialDay ?? savedPlace.scheduledDate ?? calendar.date(byAdding: .day, value: 1, to: .now) ?? .now
        _day = State(initialValue: max(calendar.startOfDay(for: start), calendar.startOfDay(for: .now)))
        if let scheduled = savedPlace.scheduledDate, initialDay == nil,
           let existing = TimeSlot(rawValue: calendar.component(.hour, from: scheduled)) {
            _slot = State(initialValue: existing)
        }
    }

    private var isQuickDay: Bool {
        quickDays.contains { Calendar.current.isDate($0, inSameDayAs: day) }
    }

    private var selectedDate: Date { slot.date(on: day) }

    /// Con i caratteri per l'accessibilità i giorni vanno in colonna e il pulsante scorre con il contenuto,
    /// così non copre metà schermo.
    private var isLargeType: Bool { typeSize.isAccessibilitySize }

    private func isPast(_ slot: TimeSlot) -> Bool { slot.date(on: day) <= .now }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                PlaceRow(place: place, detail: .subtitle)

                sectionTitle(String(localized: "Giorno"))

                if isLargeType {
                    VStack(alignment: .leading, spacing: 8) { dayChips }
                } else {
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) { dayChips }
                    }
                    .scrollIndicators(.hidden)
                    .scrollClipDisabled()
                }

                if showsCalendar {
                    DatePicker(
                        String(localized: "Giorno"),
                        selection: Binding(
                            get: { day },
                            set: { day = Calendar.current.startOfDay(for: $0); fixPastSlot() }
                        ),
                        in: Self.today...,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.graphical)
                    .tint(Theme.accent)
                    .environment(\.locale, Locale(identifier: "it_IT"))
                    .padding(.top, 8)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }

                sectionTitle(String(localized: "Orario"))

                VStack(spacing: 8) {
                    ForEach(TimeSlot.allCases) { option in
                        TimeSlotRow(slot: option, isSelected: option == slot, isDisabled: isPast(option)) {
                            slot = option
                        }
                    }
                }

                reminderPulci
                    .padding(.top, 20)

                if isLargeType {
                    saveButton
                        .padding(.top, 24)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .safeAreaInset(edge: .bottom) {
            if !isLargeType {
                saveButton
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(.bar)
            }
        }
        .navigationTitle(String(localized: "Quando ci vai?"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: fixPastSlot)
    }

    /// Pulcì con la sveglia, grande come nella Home, e il fumetto: il promemoria lo manda lui.
    @ViewBuilder
    private var reminderPulci: some View {
        let mascot = PulciMascot(pose: .reminder)
        let note = Text(phone.isSyncOn
                        ? String(localized: "Il promemoria arriva il giorno prima e l'uscita va anche nel calendario dell'iPhone.")
                        : String(localized: "Il promemoria arriva il giorno prima."))
            .font(.footnote)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        if isLargeType {
            VStack(alignment: .leading, spacing: 8) {
                mascot.frame(width: 120, height: 124)
                SpeechBubble(text: Self.reminderLine, tail: .topLeading, fill: Theme.surface)
                note
            }
        } else {
            HStack(alignment: .center, spacing: 2) {
                mascot.frame(width: 150, height: 156)
                VStack(alignment: .leading, spacing: 10) {
                    SpeechBubble(text: Self.reminderLine, tail: .leading, fill: Theme.surface)
                    note.padding(.leading, 12)
                }
            }
        }
    }

    private static let reminderLine = String(localized: "Tu aggiungilo, poi te lo ricordo io!")

    @ViewBuilder
    private var dayChips: some View {
        ForEach(quickDays, id: \.self) { date in
            DayChip(
                title: DateFormatting.dayChip(date),
                isSelected: !showsCalendar && Calendar.current.isDate(date, inSameDayAs: day)
            ) {
                withAnimation(.snappy) {
                    showsCalendar = false
                    day = date
                    fixPastSlot()
                }
            }
        }
        DayChip(title: isQuickDay ? String(localized: "Altro giorno") : DateFormatting.dayChip(day), isSelected: showsCalendar || !isQuickDay) {
            withAnimation(.snappy) { showsCalendar.toggle() }
        }
    }

    private var saveButton: some View {
        Button {
            Task { await save() }
        } label: {
            Group {
                if isSaving {
                    ProgressView()
                } else if isLargeType {
                    Text(String(localized: "Aggiungi al calendario"))
                } else {
                    Label(String(localized: "Aggiungi al calendario"), systemImage: "calendar.badge.plus")
                }
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
        }
        .prominentActionStyle()
        // Su più righe la capsula diventerebbe un ovale: con i caratteri grandi si usa un rettangolo arrotondato.
        .buttonBorderShape(isLargeType ? .roundedRectangle(radius: Theme.Radius.control) : .automatic)
        .controlSize(.large)
        .disabled(isSaving || isPast(slot))
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.headline)
            .foregroundStyle(.primary)
            .padding(.top, 22)
            .padding(.bottom, 10)
            .accessibilityAddTraits(.isHeader)
    }

    /// Se la fascia scelta è già passata (es. oggi mattina alle 14), passa alla prima libera o al giorno dopo.
    private func fixPastSlot() {
        guard isPast(slot) else { return }
        if let free = TimeSlot.allCases.first(where: { !isPast($0) }) {
            slot = free
        } else if let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: day) {
            day = tomorrow
            slot = .mattina
        }
    }

    @MainActor
    private func save() async {
        isSaving = true
        let date = selectedDate
        await CalendarActions.schedule(savedPlace, place: place, at: date, phone: phone)
        isSaving = false
        onFinish(date)
    }
}

#Preview {
    Color.gray.opacity(0.3)
        .sheet(isPresented: .constant(true)) {
            if let place = PreviewData.store.places.first {
                ScheduleSheetView(savedPlace: SavedPlace(placeID: place.id), place: place) { _ in }
            }
        }
        .previewEnvironment()
}

