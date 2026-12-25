import Foundation
import SQLite3
import XCTest
@testable import iTelierCore

/// Taille, fichiers manquants, copies interrompues et corbeille, sur des sauvegardes fictives.
final class BackupMaintenanceTests: XCTestCase {
    private let present = String(repeating: "a", count: 40), absent = String(repeating: "b", count: 40)

    func testMissingFilesAreCountedWithoutModifyingTheBackup() throws {
        try library { library in
            let folder = try self.backup(in: library, files: [self.present, self.absent])
            let before = try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
            XCTAssertEqual(try LocalBackup.read(folder).checkContents(), .missing(1, files: 2))
            XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted(), before)
            try self.store(self.absent, in: folder)
            XCTAssertEqual(try LocalBackup.read(folder).checkContents(), .complete(files: 2))
            XCTAssertGreaterThan(try BackupLibrary.size(of: folder), 0)
        }
    }

    func testContentsThatCannotBeProvenAreNeverReportedAsComplete() throws {
        try library { library in
            let encrypted = try self.backup(in: library, files: [self.present], encrypted: true)
            XCTAssertEqual(try LocalBackup.read(encrypted).checkContents(), .encrypted)
            let pending = try self.backup(in: library, files: [self.present])
            try Data("wal".utf8).write(to: pending.appendingPathComponent("Manifest.db-wal"))
            XCTAssertThrowsError(try LocalBackup.read(pending).checkContents())
            let hostile = try self.backup(in: library, files: ["../../../../etc/hosts"])
            XCTAssertThrowsError(try LocalBackup.read(hostile).checkContents())
            let empty = try self.backup(in: library, files: [])
            XCTAssertThrowsError(try LocalBackup.read(empty).checkContents())
            let linked = try self.backup(in: library, files: [self.absent])
            try FileManager.default.createDirectory(at: linked.appendingPathComponent("bb"), withIntermediateDirectories: true)
            try FileManager.default.createSymbolicLink(at: linked.appendingPathComponent("bb/" + self.absent), withDestinationURL: linked.appendingPathComponent("Info.plist"))
            XCTAssertEqual(try LocalBackup.read(linked).checkContents(), .missing(1, files: 1))
        }
    }

    func testOnlyFoldersCreatedByTheAppReachTheTrash() throws {
        try library { library in
            var trashed: [String] = []
            func trash(_ folder: URL, running: Bool = false) throws {
                try BackupLibrary.moveToTrash(folder, library: library, operationRunning: running) { trashed.append($0.lastPathComponent) }
            }
            let owned = try self.backup(in: library, files: [self.present])
            let session = owned.deletingLastPathComponent()
            XCTAssertEqual(BackupLibrary.managedFolder(of: try LocalBackup.read(owned), library: library)?.path, session.path)
            XCTAssertThrowsError(try trash(session, running: true))
            try trash(session)
            // Copie du Finder placée directement dans le dossier, sauvegarde elle-même, bibliothèque et dossier étranger.
            let finder = library.appendingPathComponent("00008110-0011223344556677")
            try FileManager.default.copyItem(at: owned, to: finder)
            XCTAssertNil(BackupLibrary.managedFolder(of: try LocalBackup.read(finder), library: library))
            let foreign = library.appendingPathComponent(UUID().uuidString)
            try FileManager.default.createDirectory(at: foreign.appendingPathComponent("photos"), withIntermediateDirectories: true)
            for folder in [finder, owned, library, foreign] { XCTAssertThrowsError(try trash(folder), folder.lastPathComponent) }
            // Un fichier ajouté à la main protège tout le dossier.
            try Data().write(to: session.appendingPathComponent("notes.txt"))
            XCTAssertThrowsError(try trash(session))
            XCTAssertEqual(trashed, [session.lastPathComponent])
        }
    }

    func testInterruptedCopiesAreListedApartFromReadableBackups() throws {
        try library { library in
            let readable = try self.backup(in: library, files: [self.present]).deletingLastPathComponent()
            try Data().write(to: readable.appendingPathComponent("itelier-incomplete"))
            let stopped = library.appendingPathComponent(UUID().uuidString)
            try FileManager.default.createDirectory(at: stopped.appendingPathComponent("00008110-0011223344556677"), withIntermediateDirectories: true)
            try Data().write(to: stopped.appendingPathComponent("itelier-incomplete"))
            try FileManager.default.createDirectory(at: library.appendingPathComponent(UUID().uuidString), withIntermediateDirectories: true)
            XCTAssertEqual(BackupLibrary.interrupted(in: library).map(\.directory.lastPathComponent), [stopped.lastPathComponent])
            XCTAssertTrue(LegacyAppMigration.isIncompleteMarker("itelier-incomplete"))
            XCTAssertFalse(LegacyAppMigration.isIncompleteMarker("notes"))
            var count = 0
            try BackupLibrary.moveToTrash(stopped, library: library, operationRunning: false) { _ in count += 1 }
            XCTAssertEqual(count, 1)
        }
    }

    private func library(_ body: (URL) throws -> Void) throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).resolvingSymlinksInPath()
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: url) }
        try body(url)
    }
    private func store(_ name: String, in folder: URL) throws {
        let parent = folder.appendingPathComponent(String(name.prefix(2)))
        try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        try Data(name.utf8).write(to: parent.appendingPathComponent(name))
    }
    /// Crée `bibliothèque/UUID/UDID` ; seul `present` est réellement écrit.
    private func backup(in library: URL, files: [String], encrypted: Bool = false) throws -> URL {
        let folder = library.appendingPathComponent(UUID().uuidString + "/00008110-0011223344556677")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for (name, object) in [("Info", ["Product Type": "iPhone14,3", "Product Version": "27.3", "Device Name": "Test"]),
                               ("Manifest", ["IsEncrypted": encrypted]), ("Status", ["SnapshotState": "finished"])] as [(String, [String: Any])] {
            try PropertyListSerialization.data(fromPropertyList: object, format: .xml, options: 0).write(to: folder.appendingPathComponent(name + ".plist"))
        }
        var handle: OpaquePointer?
        defer { sqlite3_close(handle) }
        var sql = "CREATE TABLE Files (fileID TEXT PRIMARY KEY, domain TEXT, relativePath TEXT, flags INTEGER, file BLOB);"
        for name in files { sql += "INSERT INTO Files VALUES ('\(name)', 'HomeDomain', 'f', 1, NULL);" }
        sql += "INSERT INTO Files VALUES ('dossier', 'HomeDomain', '', 2, NULL);"
        guard sqlite3_open(folder.appendingPathComponent("Manifest.db").path, &handle) == SQLITE_OK,
              sqlite3_exec(handle, sql, nil, nil, nil) == SQLITE_OK else { throw BackupError.invalid("fixture") }
        if files.contains(present) { try store(present, in: folder) }
        return folder
    }
}
