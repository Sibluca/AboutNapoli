import Foundation
import Observation

/// The weather in Naples, for Pulcì's tours: when it rains (or is about to) the tours use indoor places.
/// Data from Open-Meteo (open-meteo.com, CC BY 4.0 license: it must be credited where used).
/// It always asks for the weather in central Naples, never at the person's position:
/// no personal data leaves the phone. Without a network nothing changes.
@MainActor
@Observable
final class NaplesWeather {
    static let shared = NaplesWeather()

    /// `nil` until known (or without a network).
    private(set) var isRaining: Bool?
    private var lastCheck: Date?

    private static let url = URL(string: "https://api.open-meteo.com/v1/forecast?latitude=40.85&longitude=14.25&current=precipitation,weather_code&hourly=precipitation_probability&forecast_hours=3&timezone=Europe%2FRome")!

    /// The fields of the Open-Meteo answer that the app reads.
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

    /// At most one request every half hour.
    func refresh() async {
        #if DEBUG
        // To try the rain in the Simulator: launch with "-forceRain YES".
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
            // Offline or service unreachable: keep what was known.
        }
    }

    /// Rain, drizzle, showers or thunderstorm now, or a high chance in the next hours.
    private static func rains(_ response: Response) -> Bool {
        let code = response.current?.weather_code ?? 0
        let wetCodes = (51...67).contains(code) || (80...82).contains(code) || (95...99).contains(code)
        let falling = (response.current?.precipitation ?? 0) >= 0.2
        let soon = (response.hourly?.precipitation_probability ?? []).compactMap { $0 }.contains { $0 >= 60 }
        return wetCodes || falling || soon
    }
}
