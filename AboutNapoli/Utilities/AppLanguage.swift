import Foundation

/// La lingua dell'app: italiano (sviluppo) o inglese.
/// Segue la lingua dell'iPhone o quella scelta in Impostazioni > About Napoli > Lingua.
enum AppLanguage {
    /// true se l'app è in inglese.
    static var isEnglish: Bool {
        Bundle.main.preferredLocalizations.first?.hasPrefix("en") == true
    }

    /// Locale per date e numeri, coerente con la lingua dei testi (non con la regione dell'iPhone).
    static var locale: Locale {
        Locale(identifier: isEnglish ? "en_GB" : "it_IT")
    }
}
