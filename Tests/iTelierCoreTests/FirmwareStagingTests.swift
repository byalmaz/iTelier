import Foundation
import XCTest
@testable import iTelierCore

/// Espace disque, dossiers de travail abandonnés et anciens IPSW sans manifeste.
final class FirmwareStagingTests: XCTestCase {
    func testDestinationNeedsEnoughSpaceAndUnknownCapacityDoesNotBlock() throws {
        try FirmwareDownloader.requireSpace(10, available: nil)
        try FirmwareDownloader.requireSpace(10, available: 10)
        XCTAssertThrowsError(try FirmwareDownloader.requireSpace(10, available: 9))
    }

    func testOnlyAbandonedStagingFoldersAreRemoved() throws {
        let root = try temporaryDirectory(), manager = FileManager.default
        defer { try? manager.removeItem(at: root) }
        func folder(_ name: String, lock: Bool) throws -> URL {
            let url = root.appendingPathComponent(name)
            try manager.createDirectory(at: url, withIntermediateDirectories: true)
            if lock { try Data().write(to: url.appendingPathComponent("engine.lock")) }
            return url
        }
        let orphan = try folder(".itelier-download-" + UUID().uuidString, lock: true)
        let active = try folder(".itelier-download-" + UUID().uuidString, lock: false)
        let held = try HostLock(root: active, acquire: true)
        let kept = [active, try folder(".itelier-download-" + UUID().uuidString, lock: false),
                    try folder(".itelier-download-notes", lock: true), try folder("Mes fichiers", lock: true),
                    root.appendingPathComponent("a.ipsw"), root.appendingPathComponent(".itelier-download-" + UUID().uuidString)]
        try Data("abc".utf8).write(to: kept[4])
        try manager.createSymbolicLink(at: kept[5], withDestinationURL: kept[3])
        // Un téléchargement récent reste reprenable ; un ancien, oublié, est effacé.
        let recent = try folder(".itelier-partial-" + String(repeating: "a", count: 32), lock: true)
        let old = try folder(".itelier-partial-" + String(repeating: "b", count: 32), lock: true)
        for url in [recent, old] { try Data("abc".utf8).write(to: url.appendingPathComponent("firmware.ipsw")) }
        try manager.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -8 * 86_400)], ofItemAtPath: old.appendingPathComponent("firmware.ipsw").path)
        XCTAssertEqual(FirmwareDownloader.interruptedSize(in: root), 6)
        PartialDownload.removeIdle(in: root, all: false)
        XCTAssertFalse(manager.fileExists(atPath: orphan.path))
        XCTAssertFalse(manager.fileExists(atPath: old.path))
        XCTAssertTrue(manager.fileExists(atPath: recent.path))
        FirmwareDownloader.removeInterrupted(in: root)
        XCTAssertFalse(manager.fileExists(atPath: recent.path))
        for url in kept { XCTAssertTrue(manager.fileExists(atPath: url.path), url.lastPathComponent) }
        withExtendedLifetime(held) {}
    }

    func testVerifiedArchiveWithoutManifestIsKeptButNeverRestorable() async throws {
        let root = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        try Data("ancien firmware".utf8).write(to: root.appendingPathComponent("kernel"))
        let file = root.appendingPathComponent("ancien.ipsw")
        let zip = try await ProcessRunner().run(executable: "/usr/bin/zip", arguments: ["-0q", file.path, "kernel"], workingDirectory: root)
        XCTAssertEqual(zip.exitCode, 0)
        let size = Int64(try FileFingerprint.read(file).size), sha1 = try await FirmwareInspector.sha1(file)
        let verified = release(size: size, sha1: sha1)
        let archive = try await FirmwareLibrary.isArchiveOnly(file, release: verified)
        XCTAssertTrue(archive)
        let found = try await FirmwareLibrary.existingArchive(for: verified, in: root)
        XCTAssertEqual(found?.lastPathComponent, "ancien.ipsw")
        let restorable = try await FirmwareLibrary.existingFirmware(for: verified, in: root)
        XCTAssertNil(restorable)
        // Sans empreinte publiée, ou avec une autre, le fichier n’est jamais accepté.
        let unpublished = try await FirmwareLibrary.isArchiveOnly(file, release: release(size: size, sha1: nil))
        XCTAssertFalse(unpublished)
        let wrong = try await FirmwareLibrary.existingArchive(for: release(size: size, sha1: String(repeating: "0", count: 40)), in: root)
        XCTAssertNil(wrong)
        // Une archive endommagée n’est pas une archive sans manifeste.
        try Data("pas un zip".utf8).write(to: file)
        let damaged = try await FirmwareLibrary.isArchiveOnly(file, release: verified)
        XCTAssertFalse(damaged)
    }

    private func release(size: Int64, sha1: String?) -> FirmwareRelease {
        FirmwareRelease(identifier: "iPhone1,1", version: "1.0", buildID: "1A543a",
            url: URL(string: "https://updates.cdn-apple.com/ancien.ipsw")!, fileSize: size, signed: false, sha256: nil, sha1: sha1)
    }
    private func temporaryDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).resolvingSymlinksInPath()
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}
