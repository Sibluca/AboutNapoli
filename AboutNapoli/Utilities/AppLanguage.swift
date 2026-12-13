import Foundation

/// The app's language: Italian (development language) or English.
/// Follows the iPhone's language or the one chosen in Settings > About Napoli > Language.
enum AppLanguage {
    /// True when the app runs in English.
    static var isEnglish: Bool {
        Bundle.main.preferredLocalizations.first?.hasPrefix("en") == true
    }

    /// Locale for dates and numbers, matching the language of the texts (not the iPhone's region).
    static var locale: Locale {
        Locale(identifier: isEnglish ? "en_GB" : "it_IT")
    }
}
