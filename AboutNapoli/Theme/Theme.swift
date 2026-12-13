import SwiftUI
import UIKit

/// The app's colors and measures. The palette comes from the Discover scene (Naples by day and by night)
/// and follows the 70/20/10 rule:
/// - 70% **sky**: backgrounds and cards. Very light lavender and white by day, the scene's night blue in the evening.
/// - 20% **clouds and sea**: lavender for secondary surfaces (chips, tips, speech bubbles) and the sea blue
///   for events and day headers.
/// - 10% **Vesuvius periwinkle**: the only interactive tint (buttons, links, selected tab), between blue and violet.
/// Periwinkle text on the background is 5.0:1 by day and 4.6:1 on cards at night; sea blue is 4.9:1 and 9.6:1.
enum Theme {
    /// The brand periwinkle, without variants (the «About Napoli» calendar on the iPhone).
    static let brandHex: UInt32 = 0x5650D9
    /// 10%: the only interactive tint.
    static let accent = Color(light: 0x5650D9, dark: 0x7D7BF5)
    /// Background of soft labels and buttons.
    static let accentSoft = Color(light: 0xE5E3FD, dark: 0x2B2E72)
    /// 20%: sea blue, for events, day headers and details that are not buttons.
    static let secondary = Color(light: 0x1667B8, dark: 0x7FC0FF)
    /// Main text.
    static let ink = Color(uiColor: .label)
    /// 20%: lavender of secondary buttons, tips and chips.
    static let surface = Color(light: 0xE0DEF6, dark: 0x232A5E)
    static let border = Color(light: 0xD3D1EC, dark: 0x2E3670)
    static let secondaryText = Color(uiColor: .secondaryLabel)
    /// Night-blue toast pill.
    static let toast = Color(light: 0x161B3F, dark: 0x2A3170)
    /// Flame orange: only for the day streak and the high-five rays.
    static let flame = Color(hex: 0xF08A24)
    /// Visited places on maps and in rows (with the check mark).
    static let visited = Color(light: 0x1F8A5B, dark: 0x34B27A)

    /// 70%: screen background (sky by day, night blue in the evening).
    static let background = Color(light: 0xECEBFA, dark: 0x0B1030)
    /// 70%: surfaces on top of the background (speech bubbles, rows, cards).
    static let raised = Color(light: 0xFFFFFF, dark: 0x171D45)

    /// Corner radii.
    enum Radius {
        /// Large windows with pictures (carousel, Scopri card).
        static let window: CGFloat = 30
        static let card: CGFloat = 22
        static let control: CGFloat = 14
    }

    /// Side margin of the screens (as in system lists).
    static let screenMargin: CGFloat = 16
}

extension View {
    /// System lists and forms in the app's colors: sky background instead of system grey.
    /// Rows go on `Theme.raised` with `.listRowBackground` (see the sheets with lists).
    func themedList() -> some View {
        scrollContentBackground(.hidden)
            .background(Theme.background)
    }

    /// The raised rounded card that groups rows and sections.
    func cardBackground(cornerRadius: CGFloat = Theme.Radius.card) -> some View {
        background(Theme.raised, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

extension Font {
    /// Pulcì's voice in speech bubbles: SF Rounded, follows Dynamic Type.
    static let pulciVoice = Font.system(.title3, design: .rounded, weight: .semibold)
}

extension Color {
    /// One color for light appearance and one for dark.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(Color(hex: traits.userInterfaceStyle == .dark ? dark : light))
        })
    }

    /// `Color(hex: 0x5650D9)`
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
