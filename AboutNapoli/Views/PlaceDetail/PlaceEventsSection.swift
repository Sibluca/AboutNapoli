import SwiftUI
import SwiftData

/// "Prossimi appuntamenti" on the place's page: events at a fixed day and time held here
/// (guided tours, special openings…). One tap adds them to the calendar. Shown only when there are some.
struct PlaceEventsSection: View {
    let place: Place

    @Environment(\.modelContext) private var context
    @Environment(PlaceStore.self) private var store
    @Environment(EventStore.self) private var eventStore
    @Environment(PhoneCalendar.self) private var phone
    @Query private var scheduledEvents: [ScheduledEvent]

    var body: some View {
        let events = eventStore.upcoming(at: place.id)
        if !events.isEmpty {
            let added = Set(scheduledEvents.map(\.eventID))
            VStack(alignment: .leading, spacing: 12) {
                DetailSectionTitle(text: String(localized: "Prossimi appuntamenti"))
                VStack(spacing: 0) {
                    ForEach(events) { event in
                        EventRow(event: event, isAdded: added.contains(event.id)) {
                            Task { await CalendarActions.add(event, context: context, places: store, phone: phone) }
                        }
                        .padding(.vertical, 6)
                        if event.id != events.last?.id {
                            Divider().padding(.leading, 56)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 4)
                .cardBackground()
            }
        }
    }
}
