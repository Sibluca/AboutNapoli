import SwiftUI
import SwiftData

/// Scopri: ogni giorno 3 posti scelti in base a quello che ti piace; finiti quelli si continua con altri posti,
/// senza avvisi né schermate in mezzo: non c'è un limite.
/// Una card alla volta: trascina a destra per salvare, a sinistra per passare, oppure usa ✕ e ♥.
/// Dopo ogni scelta un toast offre "Annulla" e la card torna indietro.
/// Toccando la card si apre la scheda del posto; in alto a destra i Traguardi.
struct DiscoverView: View {
    /// Il posto da mostrare per primo (quello toccato nel carosello della Home).
    var startPlaceID: String? = nil

    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(PlaceStore.self) private var store
    @Environment(LocationService.self) private var location
    @Environment(AppNavigation.self) private var navigation
    @Environment(PhoneCalendar.self) private var phone
    @Query private var swipes: [SwipeRecord]
    @Query private var visits: [VisitedPlace]
    @AppStorage("hasSeenSwipeTip") private var hasSeenSwipeTip = false

    /// I posti di oggi.
    @State private var deck: DailyDeck?
    /// Finiti i posti del giorno: da qui la fila è infinita.
    @State private var isBonus = false
    /// Le prossime card, già in ordine.
    @State private var queue: [Place] = []
    /// Posti già mostrati in questa sessione (per non riproporli subito).
    @State private var seenThisSession: Set<String> = []
    /// Il posto toccato nella Home è già stato messo in cima.
    @State private var usedStartPlace = false

    @State private var dragOffset: CGSize = .zero
    @State private var isSwiping = false
    @State private var toast: ToastMessage?
    @State private var toastTask: Task<Void, Never>?

    private let swipeThreshold: CGFloat = 110

    private enum Decision { case like, pass }

    /// Com'era tutto prima dell'ultima scelta: serve ad "Annulla".
    private struct SwipeUndo {
        let place: Place
        let decision: Decision
        /// La scelta che c'era già su questo posto (da un giorno precedente), se c'era.
        let previousSwipe: (liked: Bool, date: Date)?
        /// Il "Mi piace" ha aggiunto il posto ai salvati (prima non c'era).
        let addedSave: Bool
        /// La scelta contava tra i posti del giorno, e magari li ha finiti.
        let markedInDeck: Bool
        let completedDeck: Bool
        let wasBonus: Bool
        let queue: [Place]
    }

    // MARK: - Stato derivato

    private var scores: [PlaceCategory: Double] {
        Recommender.categoryScores(swipes: swipes, visits: visits, store: store)
    }

    private var currentPlace: Place? { queue.first }
    private var visiblePlaces: [Place] { Array(queue.prefix(2)) }

    private var progressTotal: Int { deck?.placeIDs.count ?? 0 }

    /// Segmenti scuri: fino alla card che stai guardando.
    private var progressFilled: Int {
        guard let deck else { return 0 }
        if isBonus || deck.isCompleted { return progressTotal }
        return min(deck.swipedIDs.count + 1, progressTotal)
    }

    /// Da -1 a 1: quanto la card è trascinata verso "Passo" o "Mi piace".
    private var swipeProgress: CGFloat {
        max(-1, min(1, dragOffset.width / swipeThreshold))
    }

    private func distanceLabel(for place: Place) -> String? {
        guard let meters = VisitTracker.distance(to: place, from: location.lastLocation) else { return nil }
        return "a \(DateFormatting.distance(meters))"
    }

    // MARK: - Body

    var body: some View {
        discoverContent
        .background(Theme.background)
        .navigationTitle(String(localized: "Scopri"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: AppRoute.achievements) {
                    Image(systemName: "trophy.fill")
                }
                .accessibilityLabel(String(localized: "Traguardi"))
            }
        }
        .onAppear(perform: loadToday)
        .onChange(of: scenePhase) { _, phase in
            // Se riapri l'app il giorno dopo, trovi i nuovi posti.
            if phase == .active { loadToday() }
        }
    }

    private var discoverContent: some View {
        VStack(spacing: 0) {
            if progressTotal > 0 && !isBonus {
                DailyProgressBar(total: progressTotal, filled: progressFilled)
                    .padding(.horizontal, Theme.screenMargin + 4)
                    .padding(.top, 6)
            }

            cardStack
                .padding(.horizontal, Theme.screenMargin)
                .padding(.top, 14)

            actionButtons
                .padding(.top, 18)

            bottomArea
                .frame(height: 64)
                .padding(.horizontal, Theme.screenMargin)
                .padding(.top, 12)
        }
    }

    // MARK: - Card

    @ViewBuilder
    private var cardStack: some View {
        if visiblePlaces.isEmpty {
            ContentUnavailableView(
                String(localized: "Nessun posto da mostrare"),
                systemImage: "map",
                description: Text(String(localized: "Controlla che places.json sia nel target dell'app."))
            )
            .frame(maxHeight: .infinity)
        } else {
            ZStack {
                ForEach(Array(visiblePlaces.reversed())) { place in
                    let isTop = place.id == currentPlace?.id
                    PlaceCardView(
                        place: place,
                        reason: Recommender.reason(for: place, scores: scores),
                        distance: distanceLabel(for: place),
                        swipeProgress: isTop ? swipeProgress : 0
                    )
                    .scaleEffect(isTop ? 1 : 0.94)
                    .offset(isTop ? dragOffset : CGSize(width: 0, height: 14))
                    .rotationEffect(.degrees(isTop ? Double(dragOffset.width / 22) : 0), anchor: .bottom)
                    .opacity(isTop ? 1 : 0.9)
                    .onTapGesture { navigation.push(.place(id: place.id)) }
                    .gesture(dragGesture, including: isTop ? .all : .none)
                    .allowsHitTesting(isTop)
                    .accessibilityHidden(!isTop)
                    .transition(.identity)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction(named: "Mi piace") { swipe(.like) }
                    .accessibilityAction(named: "Passo") { swipe(.pass) }
                }
            }
            .frame(maxHeight: .infinity)
        }
    }

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                guard !isSwiping else { return }
                dragOffset = value.translation
            }
            .onEnded { value in
                guard !isSwiping else { return }
                let width = value.translation.width
                let predicted = value.predictedEndTranslation.width
                if width > swipeThreshold || predicted > swipeThreshold * 2 {
                    swipe(.like)
                } else if width < -swipeThreshold || predicted < -swipeThreshold * 2 {
                    swipe(.pass)
                } else {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                        dragOffset = .zero
                    }
                }
            }
    }

    // MARK: - Pulsanti e area in basso

    private var actionButtons: some View {
        HStack(spacing: 36) {
            SwipeActionButton(kind: .pass, emphasis: max(0, -swipeProgress)) { swipe(.pass) }
            SwipeActionButton(kind: .like, emphasis: max(0, swipeProgress)) { swipe(.like) }
        }
        .disabled(currentPlace == nil)
    }

    private var bottomArea: some View {
        ZStack {
            if let toast {
                ToastView(message: toast) { navigation.show(.list) }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if !hasSeenSwipeTip {
                PulciTipView(text: String(localized: "Scorri a destra se ti piace, a sinistra per passare. Tocca la card per la scheda del posto."))
                    .transition(.opacity)
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    // MARK: - Posti del giorno

    /// Carica (o crea) i posti di oggi. Se è cambiato il giorno riparte da capo.
    private func loadToday() {
        guard let today = DailyPlanner.todayDeck(context: context, store: store) else { return }
        if deck?.day != today.day {
            deck = today
            // Se i posti di oggi li hai già scelti, si riparte direttamente con quelli in più.
            isBonus = today.isCompleted
            seenThisSession.removeAll()
            queue.removeAll()
            dragOffset = .zero
        }
        if queue.isEmpty { refill() }
    }

    // MARK: - Azioni

    private func refill() {
        if isBonus {
            // Il posto toccato nella Home apre Scopri anche quando quelli di oggi sono già stati scelti.
            if queue.isEmpty, !usedStartPlace, let startPlaceID, let place = store.place(id: startPlaceID) {
                queue.append(place)
            }
            usedStartPlace = true
            refillBonus()
        } else {
            let shown = Set(queue.map(\.id))
            var remaining = (deck?.remainingIDs ?? [])
                .filter { !shown.contains($0) }
                .compactMap { store.place(id: $0) }
            if queue.isEmpty, !usedStartPlace, let startPlaceID, let index = remaining.firstIndex(where: { $0.id == startPlaceID }) {
                remaining.insert(remaining.remove(at: index), at: 0)
            }
            usedStartPlace = true
            queue.append(contentsOf: remaining)
        }
    }

    /// Dopo i posti del giorno: tiene sempre qualche card pronta, la fila non finisce mai.
    private func refillBonus() {
        guard queue.count < 4 else { return }
        let shown = Set(queue.map(\.id))
        var next = Recommender.nextCards(
            places: store.places,
            swipes: swipes,
            scores: scores,
            excluding: shown.union(seenThisSession)
        )
        if next.isEmpty {
            // Visto tutto in questa sessione: si ricomincia il giro.
            seenThisSession.removeAll()
            next = Recommender.nextCards(places: store.places, swipes: swipes, scores: scores, excluding: shown)
        }
        queue.append(contentsOf: next.prefix(8))
    }

    private func swipe(_ decision: Decision) {
        guard !isSwiping, let place = currentPlace else { return }
        isSwiping = true

        let direction: CGFloat = decision == .like ? 1 : -1
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .easeIn(duration: 0.22)) {
            dragOffset = CGSize(width: direction * 600, height: dragOffset.height + 40)
        }

        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(220))

            // Valori copiati adesso: il record è lo stesso oggetto che `recordSwipe` sta per cambiare.
            let previous = swipes.first { $0.placeID == place.id }.map { (liked: $0.liked, date: $0.date) }
            let wasSaved = context.savedPlace(id: place.id) != nil
            let wasInDeck = !isBonus && deck?.remainingIDs.contains(place.id) == true
            let queueBefore = queue
            let wasBonus = isBonus

            context.recordSwipe(placeID: place.id, liked: decision == .like)
            if decision == .like {
                context.savePlace(id: place.id)
            }
            seenThisSession.insert(place.id)

            var finishedToday = false
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                hasSeenSwipeTip = true
                dragOffset = .zero
                if !queue.isEmpty { queue.removeFirst() }
                if !isBonus, let deck {
                    // Con l'ultima card del giorno la giornata conta per la serie e si continua con altri posti.
                    finishedToday = deck.markSwiped(place.id)
                    if finishedToday {
                        isBonus = true
                        queue.removeAll()
                    }
                }
            }

            let step = SwipeUndo(
                place: place,
                decision: decision,
                previousSwipe: previous,
                addedSave: decision == .like && !wasSaved,
                markedInDeck: wasInDeck,
                completedDeck: finishedToday,
                wasBonus: wasBonus,
                queue: queueBefore
            )
            let undo: @MainActor () -> Void = { undoSwipe(step) }
            if decision == .like {
                showToast(ToastMessage(icon: "heart.fill", iconColor: Theme.accent, text: String(localized: "Salvato nei tuoi posti"), actionTitle: String(localized: "Vedi"), undo: undo))
            } else {
                showToast(ToastMessage(icon: "xmark", text: String(localized: "Scartato"), undo: undo))
            }

            refill()
            isSwiping = false
        }
    }

    /// "Annulla": la scelta, il salvataggio e il conto dei posti di oggi tornano com'erano,
    /// e la card rientra dal lato da cui era uscita.
    private func undoSwipe(_ step: SwipeUndo) {
        guard !isSwiping else { return }
        toastTask?.cancel()
        withAnimation(.easeOut(duration: 0.2)) { toast = nil }

        let target = step.place.id
        if let record = try? context.fetch(FetchDescriptor<SwipeRecord>(predicate: #Predicate { $0.placeID == target })).first {
            if let previous = step.previousSwipe {
                record.liked = previous.liked
                record.date = previous.date
            } else {
                context.delete(record)
            }
        }
        // Subito sul disco: se l'app si chiude ora, la scelta annullata non deve tornare.
        defer { try? context.save() }
        if step.addedSave, let item = context.savedPlace(id: target) {
            CalendarActions.removeSaved(item, context: context, phone: phone)
        }
        if step.markedInDeck, let deck {
            deck.swipedIDs.removeAll { $0 == target }
            if step.completedDeck { deck.completedAt = nil }
        }
        seenThisSession.remove(target)

        let direction: CGFloat = step.decision == .like ? 1 : -1
        var instant = Transaction()
        instant.disablesAnimations = true
        withTransaction(instant) {
            isBonus = step.wasBonus
            queue = step.queue
            dragOffset = reduceMotion ? .zero : CGSize(width: direction * 600, height: 40)
        }
        guard !reduceMotion else { return }
        Task { @MainActor in
            // Un istante perché la card compaia fuori dallo schermo, poi rientra.
            try? await Task.sleep(for: .milliseconds(30))
            withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) { dragOffset = .zero }
        }
    }

    private func showToast(_ message: ToastMessage) {
        toastTask?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            toast = message
        }
        toastTask = Task { @MainActor in
            try? await Task.sleep(for: message.duration)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                toast = nil
            }
        }
    }
}

#Preview {
    NavigationStack {
        DiscoverView()
    }
    .previewEnvironment()
}
