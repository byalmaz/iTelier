import CryptoKit
import Darwin
import Foundation

/// Dossier de travail d’un téléchargement IPSW, sur le volume de destination.
/// Il survit à une coupure ou à une fermeture de l’app : le même firmware reprend où il s’était arrêté.
final class PartialDownload {
    static let prefix = ".itelier-partial-"
    static let legacyPrefix = ".itelier-download-"
    /// Au-delà, un reste jamais repris est effacé au prochain téléchargement.
    static let lifetime: TimeInterval = 7 * 86_400

    /// Identité du fichier distant. Sans elle, rien ne prouve que la suite appartient au même fichier.
    struct Origin: Codable, Equatable {
        let url: String
        let size: Int64
        var etag: String?
        var lastModified: String?
        var isVerifiable: Bool { etag != nil || lastModified != nil }
    }

    let folder: URL
    var file: URL { folder.appendingPathComponent("firmware.ipsw") }
    private var stateFile: URL { folder.appendingPathComponent("state.json") }
    /// Faux si le dossier attendu est déjà utilisé, ou si le volume ne gère pas les verrous.
    let isPersistent: Bool
    private var lock: HostLock?
    private let url: String
    private let size: Int64
    private(set) var origin: Origin?

    init(url: URL, size: Int64, in directory: URL) throws {
        self.url = url.absoluteString; self.size = size
        let manager = FileManager.default
        let key = SHA256.hash(data: Data("\(url.absoluteString)|\(size)".utf8)).prefix(16).map { String(format: "%02x", $0) }.joined()
        let expected = directory.appendingPathComponent(Self.prefix + key, isDirectory: true)
        let kind = (try? manager.attributesOfItem(atPath: expected.path))?[.type] as? FileAttributeType
        // Jamais à travers un lien symbolique ou un fichier placé à cet endroit.
        if kind == nil || kind == .typeDirectory, let lock = try? HostLock(root: expected, acquire: true) {
            folder = expected; self.lock = lock; isPersistent = true
        } else {
            folder = directory.appendingPathComponent(Self.legacyPrefix + UUID().uuidString, isDirectory: true)
            try manager.createDirectory(at: folder, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
            lock = try? HostLock(root: folder, acquire: true); isPersistent = false
        }
        if isPersistent, let data = try? RestoreHost.readBounded(stateFile, limit: 65_536),
           let saved = try? JSONDecoder().decode(Origin.self, from: data),
           saved.url == self.url, saved.size == size, saved.isVerifiable, (1...size).contains(received) {
            origin = saved
        } else { try reset() }
    }

    /// Octets déjà reçus ; 0 pour tout ce qui n’est pas un vrai fichier.
    var received: Int64 { Self.regularSize(file) ?? 0 }

    func reset() throws {
        origin = nil
        for item in [file, stateFile] where (try? FileManager.default.attributesOfItem(atPath: item.path)) != nil {
            try FileManager.default.removeItem(at: item)
        }
    }

    /// Enregistré avant le premier octet, pour qu’un arrêt brutal reste reprenable.
    func record(etag: String?, lastModified: String?) throws {
        // Un ETag faible (« W/ ») ne garantit pas une copie identique à l’octet près.
        let strong = etag.flatMap { $0.hasPrefix("\"") && $0.utf8.count <= 512 ? $0 : nil }
        let value = Origin(url: url, size: size, etag: strong, lastModified: lastModified.flatMap { $0.utf8.count <= 128 ? $0 : nil })
        try RestoreHost.write(value, to: stateFile)
        origin = value
    }

    /// Ouvre le fichier et le ramène exactement à `offset`, d’où la réponse du serveur repart.
    func open(at offset: Int64) throws -> FileHandle {
        let descriptor = Darwin.open(file.path, O_CREAT | O_WRONLY | O_CLOEXEC | O_NOFOLLOW, S_IRUSR | S_IWUSR)
        guard descriptor >= 0 else { throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno), userInfo: [NSFilePathErrorKey: file.path]) }
        let handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        try handle.truncate(atOffset: UInt64(offset))
        try handle.seek(toOffset: UInt64(offset))
        return handle
    }

    /// Le dossier n’est gardé que s’il permet réellement de reprendre.
    func close(keep: Bool) {
        if !(keep && isPersistent && origin?.isVerifiable == true && received > 0) { try? FileManager.default.removeItem(at: folder) }
        lock = nil
    }

    private static func regularSize(_ url: URL) -> Int64? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              attributes[.type] as? FileAttributeType == .typeRegular else { return nil }
        return (attributes[.size] as? NSNumber)?.int64Value
    }

    // MARK: - Restes

    /// Seuls nos vrais dossiers, dont le verrou existe et est libre, sont concernés ; jamais un lien ni un IPSW terminé.
    private static func idle(in directory: URL) -> [URL] {
        let manager = FileManager.default
        return ((try? manager.contentsOfDirectory(atPath: directory.path)) ?? []).compactMap { name in
            let ours = name.hasPrefix(legacyPrefix) ? UUID(uuidString: String(name.dropFirst(legacyPrefix.count))) != nil
                : name.range(of: "^\\.itelier-partial-[0-9a-f]{32}$", options: .regularExpression) != nil
            let folder = directory.appendingPathComponent(name, isDirectory: true)
            guard ours, (try? manager.attributesOfItem(atPath: folder.path))?[.type] as? FileAttributeType == .typeDirectory,
                  regularSize(folder.appendingPathComponent("engine.lock")) != nil else { return nil }
            return folder
        }
    }

    /// `all` à faux garde les téléchargements récents, encore reprenables.
    static func removeIdle(in directory: URL, all: Bool, now: Date = Date()) {
        for folder in idle(in: directory) {
            guard let lock = try? HostLock(root: folder, acquire: true) else { continue }
            withExtendedLifetime(lock) {
                let attributes = try? FileManager.default.attributesOfItem(atPath: folder.appendingPathComponent("firmware.ipsw").path)
                let recent = (attributes?[.modificationDate] as? Date).map { now.timeIntervalSince($0) < lifetime } ?? false
                if all || folder.lastPathComponent.hasPrefix(legacyPrefix) || !recent { try? FileManager.default.removeItem(at: folder) }
            }
        }
    }

    static func idleSize(in directory: URL) -> Int64 {
        idle(in: directory).reduce(0) { total, folder in
            // Un transfert en cours, ici ou dans une autre fenêtre de l’app, n’est pas « interrompu ».
            guard let lock = try? HostLock(root: folder, acquire: true) else { return total }
            return withExtendedLifetime(lock) { total + (regularSize(folder.appendingPathComponent("firmware.ipsw")) ?? 0) }
        }
    }
}

public extension FirmwareDownloader {
    /// Place occupée par les téléchargements interrompus d’un dossier.
    static func interruptedSize(in directory: URL) -> Int64 { PartialDownload.idleSize(in: directory) }
    static func removeInterrupted(in directory: URL) { PartialDownload.removeIdle(in: directory, all: true) }
}
