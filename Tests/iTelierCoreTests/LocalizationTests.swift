import XCTest
@testable import iTelierCore

/// Langues de l’interface : tables complètes, arguments et espaces conservés, repli sur l’anglais.
final class LocalizationTests: XCTestCase {
    private let translated = AppLocalization.languages.filter { $0 != "fr" && $0 != "en" }

    private func arguments(_ value: String) -> [String] {
        let regex = try! NSRegularExpression(pattern: #"\{[0-9]+\}"#)
        return regex.matches(in: value, range: NSRange(value.startIndex..., in: value))
            .map { (value as NSString).substring(with: $0.range) }.sorted()
    }

    private func withLanguage(_ language: String, _ body: () -> Void) {
        let previous = getenv("ITELIER_LANGUAGE").map { String(cString: $0) }
        setenv("ITELIER_LANGUAGE", language, 1)
        defer {
            if let previous { setenv("ITELIER_LANGUAGE", previous, 1) }
            else { unsetenv("ITELIER_LANGUAGE") }
        }
        body()
    }

    func testEveryTableKeepsArgumentsSpacesAndLineBreaks() {
        XCTAssertEqual(AppLocalization.languages.count, 10)
        for language in translated {
            guard let table = AppLocalization.table(for: language) else { XCTFail(language); continue }
            // A large gap means a table was lost; a few recent strings may still fall back to English.
            XCTAssertGreaterThan(Double(table.count) / Double(EnglishStrings.values.count), 0.9, language)
            for (source, value) in table {
                XCTAssertTrue(EnglishStrings.values[source] != nil, language + " : clé inconnue « " + source + " »")
                XCTAssertFalse(value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, language + " : " + source)
                XCTAssertEqual(arguments(value), arguments(source), language + " : " + source)
                XCTAssertEqual(value.hasPrefix(" "), source.hasPrefix(" "), language + " : " + source)
                XCTAssertEqual(value.hasSuffix(" "), source.hasSuffix(" "), language + " : " + source)
                XCTAssertEqual(value.filter { $0 == "\n" }.count, source.filter { $0 == "\n" }.count, language + " : " + source)
            }
        }
    }

    func testRenderingUsesTheTableThenEnglishThenTheSource() {
        for language in translated {
            let yes = AppLocalization.render("Oui", language: language)
            XCTAssertFalse(yes == "Oui" || yes == "Yes", language)
        }
        XCTAssertEqual(AppLocalization.render("Oui", language: "en"), "Yes")
        XCTAssertEqual(AppLocalization.render("Oui", language: "fr"), "Oui")
        XCTAssertEqual(AppLocalization.render("Oui", language: "de"), "Oui")
        XCTAssertEqual(AppLocalization.translation(of: "Clé absente du catalogue", language: "es"), "Clé absente du catalogue")
        if let english = EnglishStrings.values.first(where: { SpanishStrings.values[$0.key] == nil }) {
            XCTAssertEqual(AppLocalization.translation(of: english.key, language: "es"), english.value)
        }
    }

    func testDeviceValuesStayLiteralInEveryLanguage() {
        let name = "My {1} device · 日本語"
        let text: LocalizedText = "Modèles : \(name)"
        for language in AppLocalization.languages {
            let output = AppLocalization.render(text, language: language)
            XCTAssertTrue(output.contains(name), language)
            XCTAssertFalse(output.contains("{0}"), language)
        }
    }

    func testReadingErrorsFollowTheInterfaceLanguage() {
        withLanguage("en") {
            let failed = DiagnosticReading.failure(id: "battery", title: "Battery", error: DeviceServiceError.commandFailed("ideviceinfo", 255, ""))
            XCTAssertFalse(failed.detail.contains("commande de lecture")); XCTAssertTrue(failed.detail.contains("255"))
            let slow = DiagnosticReading.failure(id: "battery", title: "Battery", error: DeviceServiceError.timedOut("ideviceinfo"))
            XCTAssertFalse(slow.detail.contains("Délai"))
        }
    }

    func testStoredLabelsFollowTheCurrentLanguage() {
        let source = "Revoir la visite guidée"
        for language in translated {
            let stored = AppLocalization.translation(of: source, language: language)
            withLanguage("fr") { XCTAssertEqual(AppLocalization.label(stored), source, language) }
            withLanguage("en") { XCTAssertEqual(AppLocalization.label(stored), "Replay guided tour", language) }
            withLanguage(language) { XCTAssertEqual(AppLocalization.label(source), stored, language) }
        }
        withLanguage("ru") { XCTAssertEqual(AppLocalization.label("SN-TEST-0001"), "SN-TEST-0001") }
    }

    func testDatesAndNumbersUseLatinDigits() {
        let digits = Set("0123456789")
        for language in AppLocalization.languages {
            let locale = AppLocalization.locale(for: language)
            let number = (1234.5).formatted(.number.locale(locale).precision(.fractionLength(1)))
            XCTAssertEqual(number.filter { $0.isNumber }.allSatisfy { digits.contains($0) }, true, language + " : " + number)
            let date = Date(timeIntervalSince1970: 1_790_000_000)
                .formatted(Date.FormatStyle(date: .numeric, time: .omitted).locale(locale))
            XCTAssertTrue(date.contains("2026"), language + " : " + date)
        }
    }

    func testCountedPhrasesFollowTheGrammarOfEachLanguage() {
        func differences(_ count: Int) -> String { AppLocalization.counted(count, one: "\(count) écart", other: "\(count) écarts") }
        withLanguage("fr") {
            XCTAssertEqual(differences(0), "0 écart")
            XCTAssertEqual(differences(1), "1 écart")
            XCTAssertEqual(differences(2), "2 écarts")
        }
        withLanguage("en") {
            XCTAssertEqual(differences(0), "0 differences")
            XCTAssertEqual(differences(1), "1 difference")
            XCTAssertEqual(differences(3), "3 differences")
        }
    }

    func testAppleHelpOpensInTheInterfaceLanguage() {
        withLanguage("fr") {
            XCTAssertEqual(AppLocalization.appleSupportURL(article: "108643").absoluteString, "https://support.apple.com/fr-fr/108643")
        }
        for language in AppLocalization.languages where language != "fr" {
            withLanguage(language) {
                XCTAssertEqual(AppLocalization.appleSupportURL(article: "108643").absoluteString, "https://support.apple.com/108643", language)
            }
        }
    }
}
