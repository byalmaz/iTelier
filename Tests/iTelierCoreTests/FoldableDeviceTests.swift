import XCTest
@testable import iTelierCore

/// iPhone Duo (iPhone19,4, V68AP) : formes de données lues sur un appareil réel, identifiants fictifs.
final class FoldableDeviceTests: XCTestCase {
    private let duo = DeviceSnapshot(id: "TEST-DUO-0001", name: "Test", productType: "iPhone19,4", osVersion: "27.2.1",
                                     ecid: "123456789", hardwareModel: "V68AP")

    private func inventory(_ names: [String]) throws -> Data {
        let children = names.map { ["name": $0] }
        return try PropertyListSerialization.data(fromPropertyList: ["name": "Root", "IORegistryEntryChildren": children], format: .xml, options: 0)
    }

    private func duoReadings() -> [DiagnosticReading] {
        [DiagnosticReading(id: "product", title: "IORegistry · product", values: [
            "IORegistry.raw-panel-serial-number": "TESTPANEL1-0001", "IORegistry.raw-panel-serial-number-2": "TESTPANEL2-0002",
            "IORegistry.coverglass-serial-number": "TESTGLASS1-0001", "IORegistry.coverglass-serial-number-2": "TESTGLASS2-0002"],
            status: .read, detail: ""),
         DiagnosticReading(id: "camera-AppleCamera", title: "IORegistry · AppleCamera", values: [
            "IORegistry.FrontCameraModuleSerialNumString": "TESTFRONT-0001",
            "IORegistry.FrontCameraRenoModuleSerialNumString": "TESTRENO-0002",
            "IORegistry.BackCameraModuleSerialNumString": "TESTBACK-0001"], status: .read, detail: ""),
         DiagnosticReading(id: "biometrics", title: "Inventaire IOService", values: ["BiometricSensor": "touchID"], status: .read, detail: "")]
    }

    func testExclaveCameraAndTouchIDAreFoundInTheServiceInventory() throws {
        let data = try inventory(["AppleCamera", "AppleCameraPhotonDetector", "AppleMesaSEPDriver", "AppleH16CamIn", "disp0"])
        XCTAssertEqual(try DiagnosticReading.cameraEntries(data), ["AppleCamera", "AppleH16CamIn"])
        XCTAssertEqual(try DiagnosticReading.biometricSensor(data), .touchID)
        XCTAssertNil(try DiagnosticReading.biometricSensor(try inventory(["AppleH16CamIn"])))
    }

    func testSecondDisplayAndFrontCameraRowsAppearOnlyWhenPublished() {
        let report = DiagnosticBuilder.report(device: duo, readings: duoReadings())
        func item(_ id: String) -> CheckItem? { report.items.first { $0.id == id } }
        XCTAssertEqual(item("second-screen-serial")?.actual, "TESTPANEL2-0002")
        XCTAssertEqual(item("second-coverglass-serial")?.actual, "TESTGLASS2-0002")
        XCTAssertEqual(item("second-front-camera-serial")?.actual, "TESTRENO-0002")
        XCTAssertEqual(item("front-camera-serial")?.actual, "TESTFRONT-0001")
        XCTAssertEqual(item("biometric-sensor")?.actual, "Touch ID")
        XCTAssertEqual(item("face-id")?.title, "Touch ID")
        XCTAssertTrue(item("second-screen-serial")?.sensitive == true)
        let single = DiagnosticBuilder.report(device: duo, readings: [])
        for id in ["second-screen-serial", "second-coverglass-serial", "second-front-camera-serial", "biometric-sensor"] {
            XCTAssertNil(single.items.first { $0.id == id }, id)
        }
    }

    func testGuidedTestUsesTouchIDWithoutFaceIDComponents() {
        let test = FaceIDTest(report: DiagnosticBuilder.report(device: duo, readings: duoReadings()))
        XCTAssertEqual(test.sensor, .touchID)
        XCTAssertTrue(test.components.isEmpty)
        XCTAssertEqual(FaceIDTest.sensor(for: duo, report: nil), .touchID)
        let pro = DeviceSnapshot(id: "TEST-PRO-0001", name: "Test", productType: "iPhone19,2")
        XCTAssertEqual(FaceIDTest.sensor(for: pro, report: nil), .faceID)
    }

    func testDuoGetsItsNameWhenMacOSOnlySaysIPhone() throws {
        let entries: [[String: Any]] = [
            ["UTTypeIdentifier": "com.apple.iphone-duo-9", "UTTypeDescription": "iPhone",
             "UTTypeTagSpecification": ["com.apple.device-model-code": ["iPhone19,4"]]],
            ["UTTypeIdentifier": "com.apple.iphone-18-pro-1", "UTTypeDescription": "iPhone 18 Pro",
             "UTTypeTagSpecification": ["com.apple.device-model-code": ["iPhone19,2"]]]]
        let catalog = try DeviceArtworkCatalog(data: try PropertyListSerialization.data(
            fromPropertyList: ["UTExportedTypeDeclarations": entries], format: .xml, options: 0))
        XCTAssertEqual(catalog.match(for: duo)?.modelName, "iPhone Duo")
        XCTAssertEqual(catalog.match(for: DeviceSnapshot(id: "TEST-PRO-0001", name: "Test", productType: "iPhone19,2"))?.modelName, "iPhone 18 Pro")
    }

    func testTwoBatteryPacksKeepTotalCapacities() {
        let metrics = BatteryMetrics(gauge: ["GasGauge.CycleCount": "23", "GasGauge.FullChargeCapacity": "100"],
                                     registry: ["IORegistry.BatteryPackCount": "2", "IORegistry.BatteryData.DesignCapacity": "4830",
                                                "IORegistry.BatteryData.NominalChargeCapacity": "4998"])
        XCTAssertEqual(metrics.packCount, 2)
        XCTAssertEqual(metrics.healthPercent, 103)
        XCTAssertNil(BatteryMetrics().packCount)
    }

    func testChargingFlagReadsAsYesOrNo() {
        func charging(_ value: String) -> String? {
            DiagnosticBuilder.report(device: duo, gauge: ["GasGauge.IsCharging": value])
                .items.first { $0.id == "battery-charging" }?.actual
        }
        XCTAssertEqual(charging("1"), "Oui")
        XCTAssertEqual(charging("true"), "Oui")
        XCTAssertEqual(charging("0"), "Non")
        XCTAssertEqual(charging("false"), "Non")
    }
}
