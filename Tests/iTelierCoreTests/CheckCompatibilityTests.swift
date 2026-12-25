import Foundation
import XCTest
@testable import iTelierCore

/// Comparaison d’un Check entre langues et reconnaissance du capteur biométrique.
final class CheckCompatibilityTests: XCTestCase {
    private let device = DeviceSnapshot(id: "TEST-DEVICE-0001", name: "Appareil", productType: "iPhone14,2", osVersion: "27.2", ecid: "123456789")

    func testStorageComparisonIgnoresTheLanguageButNotTheCapacity() throws {
        for (value, expected) in [("255,87 Go", ReferenceMatch.same), ("255.87 GB", .same), ("255,87\u{202F}ГБ", .same), ("٢٥٥٫٨٧ غ.ب", .same), ("127,87 Go", .different)] {
            let report = DiagnosticReport(date: Date(), device: device, items: [
                CheckItem(id: "storage", title: "Stockage", category: .identity, expected: nil, actual: value, status: .read, detail: "", sensitive: false)])
            let data = try exported(value: "255,87 Go", element: "Stockage", schema: 3, id: "storage")
            let compared = try CheckReference.importReport(data, for: report, demo: false).applying(to: report, demo: false)
            XCTAssertEqual(compared.items[0].referenceMatch, expected, value)
            XCTAssertEqual(compared.items[0].actual, value)
        }
    }

    func testVersionTwoReportMatchesATranslatedTitle() throws {
        let previous = ProcessInfo.processInfo.environment["ITELIER_LANGUAGE"]
        setenv("ITELIER_LANGUAGE", "en", 1)
        defer { if let previous { setenv("ITELIER_LANGUAGE", previous, 1) } else { unsetenv("ITELIER_LANGUAGE") } }
        let report = DiagnosticReport(date: Date(), device: device, items: [
            CheckItem(id: "model", title: L("Modèle"), category: .identity, expected: nil, actual: "iPhone14,2", status: .read, detail: "", sensitive: false)])
        let reference = try CheckReference.importReport(try exported(value: "iPhone14,2", element: "Modèle", schema: 2, id: nil), for: report, demo: false)
        XCTAssertEqual(reference.values.map(\.id), ["model"])
    }

    func testTouchIDiPadsAreRecognisedWithoutADriverReading() {
        func sensor(_ product: String) -> BiometricSensor {
            FaceIDTest.sensor(for: DeviceSnapshot(id: "TEST-DEVICE-0001", name: "", productType: product), report: nil)
        }
        for product in ["iPad14,1", "iPad13,18", "iPad16,2", "iPad16,8", "iPhone14,6"] { XCTAssertEqual(sensor(product), .touchID, product) }
        for product in ["iPad8,1", "iPad13,4", "iPad16,3", "iPad17,1", "iPhone14,2"] { XCTAssertEqual(sensor(product), .faceID, product) }
    }

    private func exported(value: String, element: String, schema: Int, id: String?) throws -> Data {
        var row: [String: Any] = ["element": element, "status": "read", "value": value]
        row["id"] = id
        return try JSONSerialization.data(withJSONObject: ["application": "iTelier", "schemaVersion": schema, "demo": false,
            "identifiersIncluded": true, "date": "2026-10-01T10:00:00Z",
            "device": ["productType": "iPhone14,2", "ecid": "123456789"], "checks": [row]] as [String: Any])
    }
}
