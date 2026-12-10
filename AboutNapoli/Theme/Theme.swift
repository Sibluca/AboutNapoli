import SwiftUI
import UIKit

/// Colori e misure dell'app. La palette viene dalla scena di Discover (Napoli di giorno e di notte)
/// e segue la regola 70/20/10:
/// - 70% **cielo**: sfondi e riquadri. Di giorno lavanda chiarissimo e bianco, di sera il blu notte della scena.
/// - 20% **nuvole e mare**: lavanda per superfici secondarie (chip, consigli, fumetti) e l'azzurro del mare
///   per eventi e intestazioni dei giorni.
/// - 10% **pervinca del Vesuvio**: l'unica tinta interattiva (pulsanti, link, scheda scelta), tra l'azzurro e il viola.
/// Testo pervinca sullo sfondo 5,0:1 di giorno e 4,6:1 sui riquadri di sera; azzurro sullo sfondo 4,9:1 e 9,6:1.
enum Theme {
    /// Pervinca del marchio, senza varianti (calendario «About Napoli» sull'iPhone).
    static let brandHex: UInt32 = 0x5650D9
    static let accent = Color(light: 0x5650D9, dark: 0x7D7BF5)       // 10%: unica tinta interattiva
    static let accentSoft = Color(light: 0xE5E3FD, dark: 0x2B2E72)   // fondo di etichette e pulsanti tenui
    /// 20%: azzurro del mare, per eventi, intestazioni dei giorni e dettagli che non sono pulsanti.
    static let secondary = Color(light: 0x1667B8, dark: 0x7FC0FF)
    static let ink = Color(uiColor: .label)                          // testo principale
    static let surface = Color(light: 0xE0DEF6, dark: 0x232A5E)      // 20%: lavanda di pulsanti secondari, consigli, chip
    static let border = Color(light: 0xD3D1EC, dark: 0x2E3670)
    static let secondaryText = Color(uiColor: .secondaryLabel)
    static let toast = Color(light: 0x161B3F, dark: 0x2A3170)        // pillola dei messaggi, blu notte
    /// Arancio della fiamma: solo per la serie di giorni e i raggi del batti il 5.
    static let flame = Color(hex: 0xF08A24)
    /// Posti visitati sulle mappe e nelle righe (con la spunta).
    static let visited = Color(light: 0x1F8A5B, dark: 0x34B27A)

    /// 70%: sfondo delle schermate (cielo di giorno, blu notte di sera).
    static let background = Color(light: 0xECEBFA, dark: 0x0B1030)
    /// 70%: superfici sopra lo sfondo (fumetti, righe, card).
    static let raised = Color(light: 0xFFFFFF, dark: 0x171D45)

    enum Radius {
        /// Finestre grandi con immagini (carosello, card di Scopri).
        static let window: CGFloat = 30
        static let card: CGFloat = 22
        static let control: CGFloat = 14
    }

    /// Margine laterale delle schermate (come le liste di sistema).
    static let screenMargin: CGFloat = 16
}

extension View {
    /// Liste e moduli di sistema sui colori dell'app: fondo cielo al posto del grigio di sistema.
    /// Le righe vanno messe su `Theme.raised` con `.listRowBackground` (vedi i fogli con le liste).
    func themedList() -> some View {
        scrollContentBackground(.hidden)
            .background(Theme.background)
    }
}

extension Font {
    /// La voce di Pulcì nei fumetti: SF Rounded, segue Dynamic Type.
    static let pulciVoice = Font.system(.title3, design: .rounded, weight: .semibold)
}

extension Color {
    /// Un colore per l'aspetto chiaro e uno per quello scuro.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(Color(hex: traits.userInterfaceStyle == .dark ? dark : light))
        })
    }

    /// `Color(hex: 0xC4552B)`
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}
