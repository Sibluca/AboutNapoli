import SwiftUI
import UIKit

/// Colori e misure dell'app. Tutti si adattano alla modalità scura:
/// i neutri sono colori di sistema, l'arancio mattone e il verde dei visitati schiariscono un poco al buio
/// per restare leggibili sulle superfici scure (testo arancio su riquadro scuro 4,8:1).
enum Theme {
    /// Arancio mattone del marchio, senza varianti (calendario «About Napoli» sull'iPhone, icona).
    static let brandHex: UInt32 = 0xC4552B
    static let accent = Color(light: 0xC4552B, dark: 0xD9663A)       // unica tinta interattiva
    static let accentSoft = Color(light: 0xFBEAE2, dark: 0x3A231B)   // fondo di etichette e pulsanti tenui
    static let ink = Color(uiColor: .label)                          // testo principale
    static let surface = Color(light: 0xF2F2F4, dark: 0x2C2C2E)      // pulsanti secondari, suggerimenti, chip
    static let border = Color(light: 0xE5E5EA, dark: 0x3A3A3C)
    static let secondaryText = Color(uiColor: .secondaryLabel)
    static let toast = Color(light: 0x1C1D24, dark: 0x3A3A3C)        // pillola dei messaggi
    static let flame = Color(hex: 0xF08A24)
    /// Posti visitati sulle mappe e nelle righe (con la spunta).
    static let visited = Color(light: 0x1F8A5B, dark: 0x34B27A)

    /// Sfondo delle schermate.
    static let background = Color(uiColor: .systemGroupedBackground)
    /// Superfici sopra lo sfondo: fumetti, righe, card.
    static let raised = Color(uiColor: .secondarySystemGroupedBackground)

    enum Radius {
        /// Finestre grandi con immagini (carosello, card di Scopri).
        static let window: CGFloat = 30
        static let card: CGFloat = 22
        static let control: CGFloat = 14
    }

    /// Margine laterale delle schermate (come le liste di sistema).
    static let screenMargin: CGFloat = 16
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
