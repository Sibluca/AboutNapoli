import SwiftUI
import SwiftData

/// Sample data for the Xcode previews (in-memory database).
@MainActor
enum PreviewData {
    static let store = PlaceStore()
    static let location = LocationService()
    static let navigation = AppNavigation()
    static let phone = PhoneCalendar()

    /// Sample events, only for the Xcode previews (the app reads events.json).
    static let events: EventStore = {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        func at(_ days: Int, _ hour: Int) -> Date {
            let day = calendar.date(byAdding: .day, value: days, to: today) ?? today
            return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
        }
        let sanita = store.places.first { $0.zone == .sanita }
        return EventStore(events: [
            CityEvent(id: "anteprima-visita", title: "Esempio: visita guidata", summary: "Evento di prova per le anteprime.",
                      start: at(2, 10), end: at(2, 12), placeID: sanita?.id, address: nil, latitude: nil, longitude: nil, url: nil),
            CityEvent(id: "anteprima-concerto", title: "Esempio: concerto", summary: "Evento di prova per le anteprime.",
                      start: at(5, 21), end: nil, placeID: nil, address: "Napoli", latitude: 40.8358, longitude: 14.2488, url: nil)
        ])
    }()

    /// A new database for each preview, with:
    /// 4 saved places in the Sanità (so a tour shows up), 2 in other zones, 1 in the calendar,
    /// 3 visits and a few choices on Misteri and Panorami (so the suggestions show).
    static var container: ModelContainer {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(
            for: SavedPlace.self, VisitedPlace.self, SwipeRecord.self, DailyDeck.self, ScheduledEvent.self, PhotoMemory.self,
            configurations: configuration
        )
        let context = container.mainContext
        let places = store.places

        let sanita = places.filter { $0.zone == .sanita }.prefix(4)
        let others = places.filter { $0.zone == .posillipo || $0.zone == .vomero }.prefix(2)

        for place in sanita + others {
            context.insert(SavedPlace(placeID: place.id))
            context.insert(SwipeRecord(placeID: place.id, liked: true))
        }

        if let place = places.first(where: { $0.zone == .chiaia }) {
            let scheduled = SavedPlace(placeID: place.id)
            scheduled.scheduledDate = TimeSlot.pomeriggio.date(on: .now.addingTimeInterval(2 * 86_400))
            context.insert(scheduled)
        }

        for place in places.filter({ $0.category == .misteri }).prefix(3) {
            context.insert(VisitedPlace(placeID: place.id, visitedAt: .now.addingTimeInterval(-86_400)))
        }

        for place in places.filter({ $0.category == .sapori }).prefix(2) {
            context.insert(SwipeRecord(placeID: place.id, liked: false))
        }

        // Yesterday, the day before and the one before that: the day's places finished (a streak of 3).
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        for offset in 1...3 {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let ids = places.dropFirst(offset * DailyPlanner.cardsPerDay).prefix(DailyPlanner.cardsPerDay).map(\.id)
            let deck = DailyDeck(day: day, placeIDs: Array(ids))
            deck.swipedIDs = Array(ids)
            deck.completedAt = day.addingTimeInterval(20 * 3_600)
            context.insert(deck)
        }

        return container
    }
}

extension View {
    /// Everything the previews need: places, position and a sample database.
    @MainActor
    func previewEnvironment() -> some View {
        self
            .environment(PreviewData.store)
            .environment(PreviewData.location)
            .environment(PreviewData.navigation)
            .environment(PreviewData.events)
            .environment(PreviewData.phone)
            .modelContainer(PreviewData.container)
    }
}
