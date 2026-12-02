import XCTest
@testable import iTelierCore

final class BatteryPresentationTests: XCTestCase {
    private func information(_ battery: [String: String]) -> DeviceInformation {
        DeviceInformation(device: DeviceSnapshot(id: "TEST-DEVICE-0001", name: "Test", productType: "iPhone14,2"), battery: battery)
    }

    func testPowerStateComesOnlyFromDeclaredKeys() {
        XCTAssertEqual(information(["BatteryIsCharging": "true"]).powerState, .charging)
        XCTAssertEqual(information(["BatteryIsCharging": "false", "ExternalConnected": "true", "FullyCharged": "true"]).powerState, .full)
        XCTAssertEqual(information(["BatteryIsCharging": "false", "ExternalConnected": "true", "FullyCharged": "false"]).powerState, .pluggedNotCharging)
        XCTAssertEqual(information(["BatteryIsCharging": "false", "ExternalConnected": "false"]).powerState, .onBattery)
        XCTAssertEqual(information(["BatteryIsCharging": "false"]).powerState, .onBattery)
        XCTAssertNil(information([:]).powerState)
        XCTAssertNil(information(["ExternalConnected": "maybe"]).powerState)
    }

    func testEstimatedHealthCanExceedOneHundredWithoutDeclaredHealth() {
        // A new battery can hold slightly more than its design capacity.
        let metrics = BatteryMetrics(gauge: ["GasGauge.DesignCapacity": "3544", "GasGauge.NominalChargeCapacity": "3628"])
        XCTAssertEqual(metrics.estimatedHealth.map { Int($0.rounded()) }, 102)
        XCTAssertNil(metrics.declaredHealth)
    }

    // Shape read on a real iPhone (390 cycles) where 3uTools shows 92 %: GasGauge reports
    // FullChargeCapacity as a percentage, the capacities in mAh sit under IORegistry.BatteryData.
    private let gaugeWithPercentage = ["GasGauge.CycleCount": "390", "GasGauge.FullChargeCapacity": "100", "GasGauge.Status": "Success"]
    private let registryInMilliampHours = ["IORegistry.CycleCount": "390", "IORegistry.MaxCapacity": "100",
                                           "IORegistry.BatteryData.DesignCapacity": "3945", "IORegistry.BatteryData.NominalChargeCapacity": "3639",
                                           "IORegistry.BatteryData.AppleRawMaxCapacity": "3668", "IORegistry.BatteryData.FullChargeCapacity": "3668"]

    func testHealthUsesNominalCapacityAndIgnoresPercentageGauge() {
        let metrics = BatteryMetrics(gauge: gaugeWithPercentage, registry: registryInMilliampHours)
        XCTAssertEqual(metrics.healthPercent, 92)
        XCTAssertEqual(metrics.healthIsDegraded, false)
        XCTAssertEqual(metrics.fullCapacity, 3639)
        XCTAssertEqual(metrics.cycles, 390)
        XCTAssertNil(BatteryMetrics(gauge: gaugeWithPercentage).healthPercent)
        XCTAssertEqual(BatteryMetrics(domain: ["MaximumCapacityPercent": "79"], registry: registryInMilliampHours).healthIsDegraded, true)
    }

    func testCheckReportShowsTheSameHealthAsTheBatteryWindow() {
        let device = DeviceSnapshot(id: "TEST-DEVICE-0001", name: "Test", productType: "iPhone14,2")
        let report = DiagnosticBuilder.report(device: device, battery: ["BatteryCurrentCapacity": "79"],
                                              gauge: gaugeWithPercentage, registry: registryInMilliampHours)
        let health = report.items.first { $0.id == "battery-health" }
        XCTAssertEqual(health?.actual, "92 %")
        XCTAssertEqual(health?.status, .read)
    }
}
