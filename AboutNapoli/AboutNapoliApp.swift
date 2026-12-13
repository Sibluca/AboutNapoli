import SwiftUI
import SwiftData

/// The app: the shared stores in the environment and the SwiftData database.
@main
struct AboutNapoliApp: App {
    @State private var placeStore = PlaceStore()
    @State private var locationService = LocationService()
    @State private var eventStore = EventStore()
    @State private var phoneCalendar = PhoneCalendar()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(placeStore)
                .environment(locationService)
                .environment(eventStore)
                .environment(phoneCalendar)
        }
        .modelContainer(for: [SavedPlace.self, VisitedPlace.self, SwipeRecord.self, DailyDeck.self, ScheduledEvent.self, PhotoMemory.self])
    }
}

#Preview {
    RootView()
        .previewEnvironment()
}
