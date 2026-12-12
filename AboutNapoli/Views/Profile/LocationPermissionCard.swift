import SwiftUI
import UIKit

/// Spiega il rilevamento delle visite e chiede il permesso della posizione.
struct LocationPermissionCard: View {
    @Environment(LocationService.self) private var location
    @Environment(\.openURL) private var openURL

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Theme.accent)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                if !location.isAuthorized {
                    Button(location.isDenied ? String(localized: "Apri Impostazioni") : String(localized: "Attiva la posizione")) {
                        if location.isDenied {
                            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                        } else {
                            location.requestPermission()
                        }
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(minHeight: 44)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.raised, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
    }

    private var icon: String {
        location.isAuthorized ? "location.fill" : "location.slash"
    }

    private var title: String {
        if location.isAuthorized { return String(localized: "Rilevamento visite attivo") }
        if location.isDenied { return String(localized: "Posizione disattivata") }
        return String(localized: "Segna i posti in automatico")
    }

    private var message: String {
        if location.isAuthorized {
            return String(localized: "Quando sei in uno dei posti di About Napoli, lo segno come visitato. La posizione si usa solo mentre l'app è aperta.")
        }
        if location.isDenied {
            return String(localized: "Per segnare le visite e sbloccare i badge, consenti la posizione nelle Impostazioni.")
        }
        return String(localized: "Con il tuo permesso uso la posizione, solo mentre l'app è aperta, per capire quando sei davvero in un posto.")
    }
}

#Preview {
    LocationPermissionCard()
        .padding()
        .previewEnvironment()
}
