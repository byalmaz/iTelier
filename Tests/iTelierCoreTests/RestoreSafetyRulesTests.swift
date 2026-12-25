import Foundation
import XCTest
@testable import iTelierCore

/// Règles qui protègent un appareil en cours d’écriture et classent la fin d’une restauration.
final class RestoreSafetyRulesTests: XCTestCase {
    func testECIDIsReadFromModernUDIDsOnly() {
        XCTAssertEqual(DeviceParser.ecid(fromUDID: "00008130-001122334455667A"), "4822678189205114")
        for id in [String(repeating: "a", count: 40), "00008130-001122334455667", "00008130-00112233445566ZZ", ""] {
            XCTAssertNil(DeviceParser.ecid(fromUDID: id), id)
        }
    }

    func testActiveRestoreTargetIsNeverRead() {
        let modern = "00008130-001122334455667A", old = String(repeating: "a", count: 40)
        func skips(_ id: String, ecids: Set<String> = [], ids: Set<String> = [], known: Set<String> = []) -> Bool {
            DeviceParser.mayBeRestoring(udid: id, activeECIDs: ecids, activeIDs: ids, knownIDs: known)
        }
        XCTAssertFalse(skips(modern)); XCTAssertFalse(skips(old))
        XCTAssertTrue(skips(modern, ecids: ["4822678189205114"], ids: ["ecid-4822678189205114"]))
        XCTAssertFalse(skips(modern, ecids: ["42"], ids: ["ecid-42"]))
        XCTAssertTrue(skips(old, ids: [old]))
        XCTAssertTrue(skips(old, ecids: ["42"], ids: ["ecid-42"]))
        XCTAssertFalse(skips(old, ecids: ["42"], ids: ["ecid-42"], known: [old]))
    }

    func testTrailingZeroNeverHidesAnOlderBuild() {
        func allowed(_ from: String, _ build: String, _ to: String, _ target: String) -> Bool {
            RestoreValidator.canUpdate(fromVersion: from, build: build, toVersion: to, build: target)
        }
        XCTAssertFalse(allowed("26", "23A341", "26.0", "23A5308g"))
        XCTAssertFalse(allowed("26", "23A341", "26.0", "23A330"))
        XCTAssertTrue(allowed("26", "23A341", "26.0", "23A341"))
        XCTAssertTrue(allowed("26.0", "23A341", "26", "23A341"))
        XCTAssertTrue(allowed("26", "23A341", "26.0.1", "23A355"))
        XCTAssertFalse(allowed("26.0.1", "23A355", "26", "23A341"))
        XCTAssertFalse(allowed("26.10", "23K10", "26.1", "23B85"))
    }

    func testUnconfirmedEndIsNotReportedAsAFailure() throws {
        XCTAssertEqual(try snapshot(code: 2, engine: "unconfirmed", log: ["DONE"]).completion, .unconfirmed)
        XCTAssertEqual(try snapshot(code: 2, engine: "unconfirmed", log: ["Unable to successfully restore device"]).completion, .failed)
        XCTAssertEqual(try snapshot(code: 1, engine: nil, log: ["DONE"]).completion, .failed)
        XCTAssertEqual(try snapshot(code: 0, engine: "confirmed", log: ["DONE"]).completion, .confirmed)
    }

    func testOnlyARecentSuccessHidesTheConnectionHelp() throws {
        var state = try snapshot(code: 0, engine: "confirmed", log: [])
        let now = Date()
        state.updatedAt = now.addingTimeInterval(-60)
        XCTAssertTrue(state.recentlyConfirmed(now: now))
        state.updatedAt = now.addingTimeInterval(-7 * 86_400)
        XCTAssertFalse(state.recentlyConfirmed(now: now))
        state = try snapshot(code: 1, engine: nil, log: []); state.updatedAt = now
        XCTAssertFalse(state.recentlyConfirmed(now: now))
    }

    func testLockQueryNeverTakesTheLock() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("itelier-lock-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        XCTAssertFalse(RestoreHost.isLocked(root: root))
        // Des interrogations continues ne doivent jamais faire échouer une vraie prise du verrou.
        let stop = Date().addingTimeInterval(0.5)
        let group = DispatchGroup()
        for _ in 0..<4 {
            DispatchQueue.global().async(group: group) { while Date() < stop { _ = RestoreHost.isLocked(root: root) } }
        }
        var refused = 0
        while Date() < stop {
            do { let lock = try HostLock(root: root, acquire: true); withExtendedLifetime(lock) {} } catch { refused += 1 }
        }
        group.wait()
        XCTAssertEqual(refused, 0)
        let held = try HostLock(root: root, acquire: true)
        XCTAssertTrue(RestoreHost.isLocked(root: root))
        XCTAssertTrue(RestoreHost.legacyWorkerMayRun(root: root))
        withExtendedLifetime(held) {}
    }

    private func snapshot(code: Int, engine: String?, log: [String]) throws -> RestoreHostSnapshot {
        var object: [String: Any] = ["sessionID": UUID().uuidString, "phase": "Fin", "progress": 1, "finished": true,
                                     "exitCode": code, "updatedAt": 123, "log": log]
        object["engineCompletion"] = engine
        return try JSONDecoder().decode(RestoreHostSnapshot.self, from: JSONSerialization.data(withJSONObject: object))
    }
}
