import AppIntents
import Observation

/// Siri e Comandi rapidi: "Dammi un giro vicino a me con About Napoli".
/// L'app si apre sulla Home e Pulcì propone un giro a piedi con i posti intorno a te
/// (senza posizione, il solito giro sui tuoi gusti). Le frasi devono contenere il nome dell'app:
/// è Siri a chiederlo, per sapere a quale app rivolgersi.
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

/// Le richieste arrivate da Siri o dai Comandi rapidi, in attesa che l'app le esegua.
@MainActor
@Observable
final class IntentRouter {
    static let shared = IntentRouter()

    enum Request: Equatable {
        case nearbyTour
    }

    var request: Request?
}
