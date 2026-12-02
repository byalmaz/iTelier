import Foundation

/// Source-language keys and numbered arguments keep localisation separate from
/// device names, identifiers, URLs and engine output. No substring translation.
public struct LocalizedText: ExpressibleByStringLiteral, ExpressibleByStringInterpolation {
    public let key: String
    public let arguments: [String]
    public init(stringLiteral value: String) { key = value; arguments = [] }
    public init(stringInterpolation: StringInterpolation) { key = stringInterpolation.key; arguments = stringInterpolation.arguments }
    public struct StringInterpolation: StringInterpolationProtocol {
        var key = ""
        var arguments: [String] = []
        public init(literalCapacity: Int, interpolationCount: Int) { key.reserveCapacity(literalCapacity); arguments.reserveCapacity(interpolationCount) }
        public mutating func appendLiteral(_ literal: String) { key += literal }
        public mutating func appendInterpolation<T>(_ value: T) { key += "{\(arguments.count)}"; arguments.append(String(describing: value)) }
    }
}
public enum AppLocalization {
    public static var language: String { ProcessInfo.processInfo.environment["ITELIER_LANGUAGE"] ?? UserDefaults.standard.string(forKey: "appLanguage") ?? "fr" }
    /// Langues de l’interface (codes BCP 47) : le français source, l’anglais, puis les langues les plus parlées au monde.
    public static let languages = ["fr", "en", "zh-Hans", "hi", "es", "ar", "bn", "pt-BR", "ru", "id"]
    /// Table d’une langue, indexée par le texte source français ; nil pour le français et les codes inconnus.
    static func table(for language: String) -> [String: String]? {
        switch language {
        case "en": return EnglishStrings.values
        case "zh-Hans": return SimplifiedChineseStrings.values
        case "hi": return HindiStrings.values
        case "es": return SpanishStrings.values
        case "ar": return ArabicStrings.values
        case "bn": return BengaliStrings.values
        case "pt-BR": return BrazilianPortugueseStrings.values
        case "ru": return RussianStrings.values
        case "id": return IndonesianStrings.values
        default: return nil
        }
    }
    /// Une chaîne pas encore traduite s’affiche en anglais, mieux compris que le français source.
    static func translation(of key: String, language: String) -> String {
        guard let table = table(for: language) else { return key }
        return table[key] ?? EnglishStrings.values[key] ?? key
    }
    public static func render(_ text: LocalizedText, language: String) -> String {
        let format = translation(of: text.key, language: language)
        // Resolve placeholders once. An argument containing {1}, e.g. a device
        // name, must never be interpreted as another formatting instruction.
        var output = "", index = format.startIndex
        while index < format.endIndex {
            if format[index] == "{", let end = format[index...].firstIndex(of: "}"),
               let number = Int(format[format.index(after: index)..<end]), text.arguments.indices.contains(number) {
                output += text.arguments[number]; index = format.index(after: end)
            } else { output.append(format[index]); index = format.index(after: index) }
        }
        return output
    }
}
public func L(_ text: LocalizedText) -> String { AppLocalization.render(text, language: AppLocalization.language) }

public extension AppLocalization {
    static var locale: Locale { locale(for: language) }
    /// Dates et nombres. Chiffres latins en arabe et en bengali, comme les valeurs lues sur l’appareil
    /// (versions, pourcentages, capacités) affichées dans les mêmes phrases.
    static func locale(for language: String) -> Locale {
        switch language {
        case "en": return Locale(identifier: "en_GB")
        case "zh-Hans": return Locale(identifier: "zh_Hans_CN")
        case "hi": return Locale(identifier: "hi_IN")
        case "es": return Locale(identifier: "es_ES")
        case "ar": return Locale(identifier: "ar@numbers=latn")
        case "bn": return Locale(identifier: "bn_BD@numbers=latn")
        case "pt-BR": return Locale(identifier: "pt_BR")
        case "ru": return Locale(identifier: "ru_RU")
        case "id": return Locale(identifier: "id_ID")
        default: return Locale(identifier: "fr_FR")
        }
    }
    /// Phrase comptée : forme `one` pour 1, et aussi pour 0 en français, hindi et bengali, comme le veut leur grammaire.
    /// Les langues à plusieurs pluriels (russe, arabe) formulent `other` sans accord (« Расхождений : 3 »).
    /// Ne jamais passer de suffixe de pluriel en argument : il n’existe que dans certaines langues.
    static func counted(_ count: Int, one: LocalizedText, other: LocalizedText) -> String {
        let current = AppLocalization.language
        let singular = count == 1 || (count == 0 && ["fr", "hi", "bn"].contains(current))
        return render(singular ? one : other, language: current)
    }
    /// Article d’assistance Apple : page française en français ; sinon Apple choisit la langue du navigateur.
    static func appleSupportURL(article: String) -> URL {
        URL(string: "https://support.apple.com/" + (language == "fr" ? "fr-fr/" : "") + article)!
    }
    /// Relabel stored UI copy when changing language; never use on device identifiers.
    static func label(_ value: String) -> String {
        guard let key = EnglishStrings.values[value] != nil ? value : storedLabelKeys[value] else { return value }
        return translation(of: key, language: language)
    }
    /// Texte source français d’un libellé enregistré dans l’une des langues traduites.
    /// Ordre fixe des langues et des clés : une traduction partagée par deux clés donne toujours la même.
    private static let storedLabelKeys: [String: String] = {
        var keys: [String: String] = [:]
        for language in languages {
            guard let table = table(for: language) else { continue }
            for key in table.keys.sorted() {
                if let value = table[key], keys[value] == nil { keys[value] = key }
            }
        }
        return keys
    }()
}
public extension Date {
    func uiFormatted(date: Date.FormatStyle.DateStyle, time: Date.FormatStyle.TimeStyle) -> String {
        formatted(Date.FormatStyle(date: date, time: time).locale(AppLocalization.locale))
    }
}
public func localizedByteCount(_ bytes: Int64) -> String {
    bytes.formatted(.byteCount(style: .file).locale(AppLocalization.locale))
}
