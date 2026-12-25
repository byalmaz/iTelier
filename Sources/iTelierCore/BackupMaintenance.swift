import Foundation
import SQLite3

/// Résultat du contrôle d’une sauvegarde : la présence des fichiers, pas leur contenu.
public enum BackupContents: Equatable, Sendable {
    case complete(files: Int)
    case missing(Int, files: Int)
    /// L’index d’une sauvegarde chiffrée est lui-même chiffré.
    case encrypted
}

public extension LocalBackup {
    /// Compare l’index `Manifest.db` aux fichiers du disque, en lecture seule.
    func checkContents() throws -> BackupContents {
        let current = try LocalBackup.read(directory)
        guard current.fingerprint == fingerprint else { throw BackupError.invalid(L("La sauvegarde a changé. Actualisez la liste.")) }
        if encrypted { return .encrypted }
        let database = directory.appendingPathComponent("Manifest.db")
        let manager = FileManager.default
        guard database == database.resolvingSymlinksInPath(), manager.fileExists(atPath: database.path) else { throw unreadable }
        // Un journal non consolidé contient des lignes que la lecture immuable ne verrait pas.
        let journal = try? manager.attributesOfItem(atPath: database.path + "-wal")
        guard ((journal?[.size] as? NSNumber)?.int64Value ?? 0) == 0 else { throw unreadable }

        var handle: OpaquePointer?
        defer { sqlite3_close(handle) }
        guard sqlite3_open_v2(database.absoluteString + "?immutable=1", &handle, SQLITE_OPEN_READONLY | SQLITE_OPEN_URI | SQLITE_OPEN_NOMUTEX, nil) == SQLITE_OK else { throw unreadable }
        var statement: OpaquePointer?
        defer { sqlite3_finalize(statement) }
        // flags = 1 : fichier. Les dossiers et les liens n’ont pas de contenu enregistré.
        guard sqlite3_prepare_v2(handle, "SELECT DISTINCT fileID FROM Files WHERE flags = 1", -1, &statement, nil) == SQLITE_OK else { throw unreadable }
        var files = 0, missing = 0
        while true {
            let step = sqlite3_step(statement)
            if step == SQLITE_DONE { break }
            guard step == SQLITE_ROW, let text = sqlite3_column_text(statement, 0) else { throw unreadable }
            let name = String(cString: text)
            guard name.utf8.count == 40, name.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) }) else { throw unreadable }
            files += 1
            if files % 500 == 0 { try Task.checkCancellation() }
            var info = stat()
            if lstat(directory.path + "/" + name.prefix(2) + "/" + name, &info) != 0 || info.st_mode & S_IFMT != S_IFREG { missing += 1 }
        }
        guard files > 0 else { throw unreadable }
        return missing == 0 ? .complete(files: files) : .missing(missing, files: files)
    }
    private var unreadable: BackupError { .invalid(L("L’index de cette sauvegarde n’est pas lisible. Son contenu ne peut pas être contrôlé.")) }
}

/// Copie interrompue avant que ses informations soient lisibles : elle occupe le disque sans pouvoir servir.
public struct InterruptedBackup: Identifiable, Sendable {
    public var id: String { directory.path }
    public let directory: URL
    public let date: Date?
}

public extension BackupLibrary {
    /// Place réellement occupée, sans suivre les liens.
    static func size(of directory: URL) throws -> Int64 {
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .totalFileAllocatedSizeKey]
        guard let files = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: Array(keys)) else { return 0 }
        var total: Int64 = 0, count = 0
        for case let file as URL in files {
            count += 1
            if count % 500 == 0 { try Task.checkCancellation() }
            guard let values = try? file.resourceValues(forKeys: keys), values.isRegularFile == true else { continue }
            total += Int64(values.totalFileAllocatedSize ?? 0)
        }
        return total
    }

    /// Dossier créé par iTelier (`bibliothèque/UUID`) qui contient cette sauvegarde ; nil pour une copie
    /// du Finder ou un dossier ajouté, qu’iTelier ne supprime jamais.
    static func managedFolder(of backup: LocalBackup, library: URL) -> URL? {
        let folder = backup.directory.deletingLastPathComponent()
        return isManaged(folder, library: library) ? folder : nil
    }
    private static func isManaged(_ folder: URL, library: URL) -> Bool {
        let folder = folder.standardizedFileURL, library = library.standardizedFileURL.resolvingSymlinksInPath()
        return UUID(uuidString: folder.lastPathComponent) != nil && folder.deletingLastPathComponent().path == library.path
            && folder.path == folder.resolvingSymlinksInPath().path
            && (try? FileManager.default.attributesOfItem(atPath: folder.path))?[.type] as? FileAttributeType == .typeDirectory
    }

    static func interrupted(in library: URL) -> [InterruptedBackup] {
        let library = library.standardizedFileURL.resolvingSymlinksInPath()
        let folders = (try? FileManager.default.contentsOfDirectory(at: library, includingPropertiesForKeys: nil)) ?? []
        return folders.compactMap { folder in
            guard isManaged(folder, library: library), LegacyAppMigration.hasIncompleteMarker(in: folder),
                  let children = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil),
                  !children.contains(where: { (try? LocalBackup.read($0)) != nil }) else { return nil }
            let created = (try? FileManager.default.attributesOfItem(atPath: folder.path))?[.creationDate] as? Date
            return InterruptedBackup(directory: folder, date: created)
        }.sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }
    }

    /// Place une sauvegarde créée par iTelier dans la corbeille. Rien n’est effacé définitivement.
    static func moveToTrash(_ folder: URL, library: URL) throws {
        try moveToTrash(folder, library: library, operationRunning: BackupHost.isRunning || RestoreHost.isRunning) {
            try FileManager.default.trashItem(at: $0, resultingItemURL: nil)
        }
    }
    internal static func moveToTrash(_ folder: URL, library: URL, operationRunning: Bool, trash: (URL) throws -> Void) throws {
        guard !operationRunning else { throw BackupError.invalid(L("Une opération sur l’appareil est déjà en cours.")) }
        // Le dossier doit contenir une seule sauvegarde et nos fichiers de suivi : tout autre contenu le protège.
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        let content = names.filter { !["engine.lock", ".DS_Store"].contains($0) && !LegacyAppMigration.isIncompleteMarker($0) }
        guard isManaged(folder, library: library), content.count <= 1,
              content.allSatisfy({ $0.range(of: "^[a-zA-Z0-9-]{1,100}$", options: .regularExpression) != nil }),
              LegacyAppMigration.hasIncompleteMarker(in: folder)
                || content.contains(where: { (try? LocalBackup.read(folder.standardizedFileURL.appendingPathComponent($0))) != nil }) else {
            throw BackupError.invalid(L("Ce dossier n’a pas été créé par iTelier ou contient d’autres fichiers. Gérez-le depuis le Finder."))
        }
        try trash(folder)
    }
}
