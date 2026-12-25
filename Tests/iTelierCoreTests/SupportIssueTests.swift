import Foundation
import XCTest
@testable import iTelierCore

/// Le ticket GitHub est public : il ne contient que le rapport filtré et un texte sans identifiant.
final class SupportIssueTests: XCTestCase {
    private let report = SupportReport(kind: .error, appVersion: "0.2.0",
        context: SupportContext(operation: .firmwareDownload, phase: "Téléchargement", deviceModel: "iPhone14,2"),
        errorCode: 28, errorCategory: "insufficientSpace")

    func testIssueIsPrefilledForTheProjectOnly() throws {
        let (url, title, body) = try issue("Échec à 50 % + redémarrage & suite")
        XCTAssertEqual(url.scheme, "https"); XCTAssertEqual(url.host, "github.com")
        XCTAssertEqual(url.path, "/byalmaz/iTelier/issues/new")
        XCTAssertEqual(title, "[iTelier 0.2.0] insufficientSpace · firmwareDownload")
        XCTAssertTrue(body.contains("Échec à 50 % + redémarrage & suite"))
        XCTAssertTrue(body.contains("\"deviceModel\" : \"iPhone14,2\""))
        XCTAssertFalse(url.absoluteString.contains("+"))
    }

    func testIdentifiersTypedByTheUserAreMasked() throws {
        let secrets = ["nom.prenom@example.com", "/Users/dupont/Documents", "00008130-001122334455667A",
                       String(repeating: "ab", count: 20), "02:00:00:DE:00:01", "0x1122334455667A", "356789012345678", "F2LXK0ABCD12",
                       "35 674108 123456 7", "1a2b3c4d5e6f70", "f2lx1234abcd", "1C2D3E4F506172", "+32 470 12 34 56"]
        let (_, _, body) = try issue(secrets.joined(separator: "\n") + "\nid_1C2D3E4F506172")
        for secret in secrets { XCTAssertFalse(body.contains(secret), secret) }
        let ordinary = "iPhone14,2 sous iOS 27.2 (24C101), erreur 4013 le 25/12/2026, idevicebackup2 en échec"
        XCTAssertEqual(SupportReport.redacted(ordinary), ordinary)
    }

    func testLongDescriptionKeepsTheReportAndAnAcceptedLength() throws {
        let (url, _, body) = try issue(String(repeating: "Ошибка ", count: 600))
        XCTAssertTrue(url.absoluteString.utf8.count <= 6_000)
        XCTAssertTrue(body.contains("schemaVersion")); XCTAssertTrue(body.contains("Ошибка"))
    }

    private func issue(_ description: String) throws -> (URL, String, String) {
        guard let url = report.githubIssueURL(description: description),
              let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems else {
            throw DeviceServiceError.invalidData("Adresse absente")
        }
        func value(_ name: String) -> String { items.first { $0.name == name }?.value ?? "" }
        return (url, value("title"), value("body"))
    }
}
