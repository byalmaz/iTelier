import iTelierCore
import AppKit
import SwiftUI

enum AppAppearance: String, CaseIterable, Identifiable {
    case dark, light, system
    var id: String { rawValue }
    var title: String { switch self { case .dark: return L("Sombre"); case .light: return L("Clair"); case .system: return L("Système") } }
    var colorScheme: ColorScheme? { switch self { case .dark: return .dark; case .light: return .light; case .system: return nil } }
}
/// Ordre d’affichage : français (langue source), anglais, puis les langues les plus parlées au monde.
enum AppLanguage: String, CaseIterable, Identifiable {
    case french = "fr", english = "en", chinese = "zh-Hans", hindi = "hi", spanish = "es"
    case arabic = "ar", bengali = "bn", portuguese = "pt-BR", russian = "ru", indonesian = "id"
    var id: String { rawValue }
    /// Nom écrit dans la langue elle-même, pour la retrouver depuis n’importe quelle interface.
    var title: String {
        switch self {
        case .french: return "Français"
        case .english: return "English"
        case .chinese: return "简体中文"
        case .hindi: return "हिन्दी"
        case .spanish: return "Español"
        case .arabic: return "العربية"
        case .bengali: return "বাংলা"
        case .portuguese: return "Português (Brasil)"
        case .russian: return "Русский"
        case .indonesian: return "Bahasa Indonesia"
        }
    }
    /// Nom dans la langue de l’interface (« Espagnol »), nil quand il répète le nom natif.
    var localizedName: String? {
        let locale = AppLocalization.locale
        guard let name = locale.localizedString(forIdentifier: rawValue), !name.isEmpty else { return nil }
        let capitalized = String(name.prefix(1)).uppercased(with: locale) + name.dropFirst()
        return capitalized == title ? nil : capitalized
    }
    var locale: Locale { AppLocalization.locale(for: rawValue) }
    var layoutDirection: LayoutDirection { self == .arabic ? .rightToLeft : .leftToRight }
}
extension AppModel {
    func applyAppearance() {
        switch appearance {
        case .dark: NSApp.appearance = NSAppearance(named: .darkAqua)
        case .light: NSApp.appearance = NSAppearance(named: .aqua)
        case .system: NSApp.appearance = nil
        }
    }
    func offerOnboardingIfNeeded() {
        guard !UserDefaults.standard.bool(forKey: "onboardingCompleted"), !busy,
              !recoveryRequired, !interruptionNotice, !showSettings, !showConfirmation else { return }
        showOnboarding = true
    }
    func finishOnboarding() {
        UserDefaults.standard.set(true, forKey: "onboardingCompleted")
        showOnboarding = false
    }
}
