import SwiftUI
import SwiftData

/// Scopri: every day 3 places picked on what you like; once they are done it goes on with other places,
/// with no notices or screens in between: there is no limit.
/// One card at a time: drag right to save, left to skip, or use ✕ and ♥.
/// After each choice a toast offers "Annulla" and the card comes back.
/// Tapping the card opens the place's detail page; the Achievements are at the top right.
struct DiscoverView: View {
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

    /// Today's places.
    @State private var deck: DailyDeck?
    /// The day's places are done: from here on the queue is endless.
    @State private var isBonus = false
    /// The next cards, already in order.
    @State private var queue: [Place] = []
    /// Places already shown in this session (so they do not come back right away).
    @State private var seenThisSession: Set<String> = []

    @State private var dragOffset: CGSize = .zero
    @State private var isSwiping = false
    @State private var toasts = ToastPresenter()

    private let swipeThreshold: CGFloat = 110

    private enum Decision { case like, pass }

    /// How everything was before the last choice: what "Annulla" needs.
    private struct SwipeUndo {
        let place: Place
        let decision: Decision
        /// The choice already made on this place (on an earlier day), if any.
        let previousSwipe: (liked: Bool, date: Date)?
        /// The "Mi piace" added the place to the saved ones (it was not there before).
        let addedSave: Bool
        /// The choice counted among the day's places, and maybe finished them.
        let markedInDeck: Bool
        let completedDeck: Bool
        let wasBonus: Bool
        let queue: [Place]
    }

    // MARK: - Derived state

    private var scores: [PlaceCategory: Double] {
        Recommender.categoryScores(swipes: swipes, visits: visits, store: store)
    }

    private var currentPlace: Place? { queue.first }
    private var visiblePlaces: [Place] { Array(queue.prefix(2)) }

    private var progressTotal: Int { deck?.placeIDs.count ?? 0 }

    /// Dark segments: up to the card you are looking at.
    private var progressFilled: Int {
        guard let deck else { return 0 }
        if isBonus || deck.isCompleted { return progressTotal }
        return min(deck.swipedIDs.count + 1, progressTotal)
    }

    /// From -1 to 1: how far the card is dragged towards "Passo" or "Mi piace".
    private var swipeProgress: CGFloat {
        max(-1, min(1, dragOffset.width / swipeThreshold))
    }

    /// "a 1,2 km", when the position is known.
    private func distanceLabel(for place: Place) -> String? {
        guard let meters = VisitTracker.distance(to: place, from: location.lastLocation) else { return nil }
        return String(localized: "a \(DateFormatting.distance(meters))")
    }

    // MARK: - Body

    var body: some View {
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
            // When you reopen the app the next day, the new places are there.
            if phase == .active { loadToday() }
        }
    }

    // MARK: - Cards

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

    /// Drag far enough (or flick) to choose; otherwise the card springs back.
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

    // MARK: - Buttons and bottom area

    private var actionButtons: some View {
        HStack(spacing: 36) {
            SwipeActionButton(kind: .pass, emphasis: max(0, -swipeProgress)) { swipe(.pass) }
            SwipeActionButton(kind: .like, emphasis: max(0, swipeProgress)) { swipe(.like) }
        }
        .disabled(currentPlace == nil)
    }

    /// The toast after a choice or, until the first swipe, Pulcì's tip.
    private var bottomArea: some View {
        ZStack {
            if let toast = toasts.message {
                ToastView(message: toast) { navigation.tab = .list }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if !hasSeenSwipeTip {
                PulciTipView(text: String(localized: "Scorri a destra se ti piace, a sinistra per passare. Tocca la card per la scheda del posto."))
                    .transition(.opacity)
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    // MARK: - The day's places

    /// Loads (or creates) today's places. When the day has changed it starts over.
    private func loadToday() {
        guard let today = DailyPlanner.todayDeck(context: context, store: store) else { return }
        if deck?.day != today.day {
            deck = today
            // When today's places were already chosen, it goes straight on with the extra ones.
            isBonus = today.isCompleted
            seenThisSession.removeAll()
            queue.removeAll()
            dragOffset = .zero
        }
        if queue.isEmpty { refill() }
    }

    // MARK: - Actions

    /// Adds the next cards: the day's places still to choose or, after them, other places.
    private func refill() {
        if isBonus {
            refillBonus()
        } else {
            let shown = Set(queue.map(\.id))
            queue += (deck?.remainingIDs ?? [])
                .filter { !shown.contains($0) }
                .compactMap { store.place(id: $0) }
        }
    }

    /// After the day's places: always keeps a few cards ready, the queue never ends.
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
            // Everything seen in this session: start the round again.
            seenThisSession.removeAll()
            next = Recommender.nextCards(places: store.places, swipes: swipes, scores: scores, excluding: shown)
        }
        queue.append(contentsOf: next.prefix(8))
    }

    /// Throws the card off screen, records the choice and offers "Annulla".
    private func swipe(_ decision: Decision) {
        guard !isSwiping, let place = currentPlace else { return }
        isSwiping = true

        let direction: CGFloat = decision == .like ? 1 : -1
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .easeIn(duration: 0.22)) {
            dragOffset = CGSize(width: direction * 600, height: dragOffset.height + 40)
        }

        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(220))

            // Values copied now: the record is the same object `recordSwipe` is about to change.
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
                    // With the day's last card the day counts for the streak and it goes on with other places.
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
                toasts.show(ToastMessage(icon: "heart.fill", iconColor: Theme.accent, text: String(localized: "Salvato nei tuoi posti"), actionTitle: String(localized: "Vedi"), undo: undo))
            } else {
                toasts.show(ToastMessage(icon: "xmark", text: String(localized: "Scartato"), undo: undo))
            }

            refill()
            isSwiping = false
        }
    }

    /// "Annulla": the choice, the save and the count of today's places go back to how they were,
    /// and the card comes back in from the side it left.
    private func undoSwipe(_ step: SwipeUndo) {
        guard !isSwiping else { return }
        toasts.hide()

        let target = step.place.id
        if let record = context.swipeRecord(placeID: target) {
            if let previous = step.previousSwipe {
                record.liked = previous.liked
                record.date = previous.date
            } else {
                context.delete(record)
            }
        }
        // Straight to disk: if the app closes now, the undone choice must not come back.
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
            // A moment for the card to appear off screen, then it comes back in.
            try? await Task.sleep(for: .milliseconds(30))
            withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) { dragOffset = .zero }
        }
    }
}

#Preview {
    NavigationStack {
        DiscoverView()
    }
    .previewEnvironment()
}
