import Foundation
import Observation

/// Che tempo fa a Napoli, per i giri di Pulcì: se piove (o sta per piovere) propone posti al chiuso.
/// I dati vengono da Open-Meteo (open-meteo.com, licenza CC BY 4.0: va citato dove si usano).
/// Si chiede sempre il meteo del centro di Napoli, mai quello della posizione della persona:
/// dal telefono non esce nessun dato personale. Senza rete non cambia niente.
@MainActor
@Observable
final class NaplesWeather {
    static let shared = NaplesWeather()

    /// `nil` finché non si sa (o senza rete).
    private(set) var isRaining: Bool?
    private var lastCheck: Date?

    private static let url = URL(string: "https://api.open-meteo.com/v1/forecast?latitude=40.85&longitude=14.25&current=precipitation,weather_code&hourly=precipitation_probability&forecast_hours=3&timezone=Europe%2FRome")!

    private struct Response: Decodable {
        struct Current: Decodable {
            let precipitation: Double?
            let weather_code: Int?
        }
        struct Hourly: Decodable {
            let precipitation_probability: [Int?]?
        }
        let current: Current?
        let hourly: Hourly?
    }

    /// Al massimo una richiesta ogni mezz'ora.
    func refresh() async {
        #if DEBUG
        // Per provare la pioggia nel Simulatore: avvio con "-forceRain YES".
        if UserDefaults.standard.bool(forKey: "forceRain") {
            isRaining = true
            return
        }
        #endif
        if let lastCheck, Date.now.timeIntervalSince(lastCheck) < 30 * 60 { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: Self.url)
            let response = try JSONDecoder().decode(Response.self, from: data)
            lastCheck = .now
            isRaining = Self.rains(response)
        } catch {
            // Offline o servizio non raggiungibile: si resta con quello che si sapeva.
        }
    }

    /// Pioggia, pioviggine, rovesci o temporale adesso, oppure probabilità alta nelle prossime ore.
    private static func rains(_ response: Response) -> Bool {
        let code = response.current?.weather_code ?? 0
        let wetCodes = (51...67).contains(code) || (80...82).contains(code) || (95...99).contains(code)
        let falling = (response.current?.precipitation ?? 0) >= 0.2
        let soon = (response.hourly?.precipitation_probability ?? []).compactMap { $0 }.contains { $0 >= 60 }
        return wetCodes || falling || soon
    }
}
