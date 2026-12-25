import CoreText
import Foundation
import PDFKit
import XCTest
@testable import iTelierCore

/// Le PDF est relu avec PDFKit : masquage, mentions, pagination et dix langues.
final class CheckDocumentTests: XCTestCase {
    private func report(rows: Int = 3) -> DiagnosticReport {
        let device = DeviceSnapshot(id: "00008110-0011223344556677", name: "iPhone de Camille", productType: "iPhone14,3", osVersion: "27.3.1",
                                    serialNumber: "SERIE12345", ecid: "0x1122334455")
        var items = [
            CheckItem(id: "serial", title: "Numéro de série", category: .identity, actual: "SERIE12345", status: .read, detail: "", sensitive: true),
            CheckItem(id: "camera", title: "Caméra", category: .components, expected: "REF99", actual: "LU42", status: .read, detail: "", referenceMatch: .different)
        ]
        for index in 0..<rows { items.append(CheckItem(id: "b\(index)", title: "Batterie", category: .battery, actual: "ligne\(index)", status: .read, detail: "")) }
        return DiagnosticReport(device: device, items: items)
    }
    private func text(rows: Int = 3, reveal: Bool = false, demo: Bool = false) throws -> (String, Int) {
        let document = CheckDocument(report: report(rows: rows), modelName: "iPhone 13 Pro Max",
                                     sections: [(.identity, "Identite"), (.battery, "Batterie"), (.components, "Pieces")], revealIdentifiers: reveal, demo: demo)
        guard let pdf = PDFDocument(data: try document.pdf()) else { XCTFail("PDF illisible"); return ("", 0) }
        return (pdf.string ?? "", pdf.pageCount)
    }

    func testIdentifiersAndOwnerNameStayOutByDefault() throws {
        let (masked, pages) = try text()
        XCTAssertEqual(pages, 1)
        for secret in ["SERIE12345", "Camille", "00008110", "1122334455"] { XCTAssertFalse(masked.contains(secret), secret) }
        for value in ["iPhone 13 Pro Max", "27.3.1", "LU42", "REF99", "1 / 1"] { XCTAssertTrue(masked.contains(value), value) }
        let (revealed, _) = try text(reveal: true, demo: true)
        XCTAssertTrue(revealed.contains("SERIE12345"))
        XCTAssertFalse(revealed.contains("Camille"))
        XCTAssertTrue(revealed.contains("Exemple"))
    }

    func testAddressesKeepTheirOrderInArabic() throws {
        let previous = getenv("ITELIER_LANGUAGE").map { String(cString: $0) }
        defer { if let previous { setenv("ITELIER_LANGUAGE", previous, 1) } else { unsetenv("ITELIER_LANGUAGE") } }
        setenv("ITELIER_LANGUAGE", "ar", 1)
        let item = CheckItem(id: "wifi", title: "Wi-Fi", category: .connectivity, expected: "02:00:00:de:00:02", actual: "02:00:00:de:00:01", status: .read, detail: "")
        let document = CheckDocument(report: DiagnosticReport(device: report().device, items: [item]), modelName: "iPhone",
                                     sections: [(.connectivity, "Wi-Fi")], revealIdentifiers: true, demo: false)
        XCTAssertEqual(document.sections.first?.rows.first?.value, "\u{202A}02:00:00:de:00:01\u{202C}")
        XCTAssertEqual(document.sections.first?.rows.first?.reference, "\u{202A}02:00:00:de:00:02\u{202C}")
        // Positions réelles : chaque caractère est à droite du précédent, ce qui est faux sans le repère.
        let layout = Layout(document: document, context: nil, pageCount: 1)
        func ordered(_ value: String) -> Bool {
            let line = CTLineCreateWithAttributedString(layout.string(value, size: 10, bold: false, color: CGColor(gray: 0, alpha: 1)))
            let positions = (0..<17).map { CTLineGetOffsetForStringIndex(line, $0, nil) }
            return positions == positions.sorted()
        }
        XCTAssertTrue(ordered("\u{202A}02:00:00:de:00:01\u{202C}"))
        XCTAssertFalse(ordered("02:00:00:de:00:01"))
    }

    func testLongReportsKeepEveryLineAcrossPages() throws {
        let (content, pages) = try text(rows: 120)
        XCTAssertGreaterThan(pages, 2)
        for index in 0..<120 { XCTAssertTrue(content.contains("ligne\(index)"), "ligne\(index)") }
        XCTAssertTrue(content.contains("\(pages) / \(pages)"))
    }

    func testEveryLanguageProducesAReadableDocument() throws {
        let previous = getenv("ITELIER_LANGUAGE").map { String(cString: $0) }
        defer { if let previous { setenv("ITELIER_LANGUAGE", previous, 1) } else { unsetenv("ITELIER_LANGUAGE") } }
        for language in AppLocalization.languages {
            setenv("ITELIER_LANGUAGE", language, 1)
            let (content, pages) = try text()
            XCTAssertEqual(pages, 1, language)
            XCTAssertTrue(content.contains("LU42") && content.contains("iPhone 13 Pro Max"), language)
        }
    }
}
