import AppIntents
import Observation

/// Siri and Shortcuts: "Dammi un giro vicino a me con About Napoli".
/// The app opens on Discover and Pulcì proposes a walking tour of the places around you
/// (without a position, the usual tour on your tastes). The phrases must contain the app's name:
/// Siri requires it, to know which app to address.
struct NearbyTourIntent: AppIntent {
    static let title: LocalizedStringResource = "Un giro vicino a me"
    static let description = IntentDescription("Pulcì prepara un giro a piedi con i posti vicino a dove sei.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        IntentRouter.shared.request = .nearbyTour
        return .result()
    }
}

/// The phrases Siri recognizes for the tour near you.
struct AboutNapoliShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: NearbyTourIntent(),
            phrases: [
                "Dammi un giro vicino a me con \(.applicationName)",
                "\(.applicationName), dammi un giro vicino a me",
                "Pulcì, dammi un giro con \(.applicationName)",
                "Un giro vicino a me con \(.applicationName)",
                "Cosa vedo qui vicino con \(.applicationName)"
            ],
            shortTitle: "Giro vicino a me",
            systemImageName: "figure.walk"
        )
    }
}

/// The requests that came from Siri or Shortcuts, waiting for the app to carry them out.
@MainActor
@Observable
final class IntentRouter {
    static let shared = IntentRouter()

    enum Request: Equatable {
        case nearbyTour
    }

    var request: Request?
}
