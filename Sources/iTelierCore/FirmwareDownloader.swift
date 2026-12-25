import Foundation
import Darwin

public struct FirmwareDownloadProgress: Sendable {
    public let bytesWritten: Int64
    public let totalBytes: Int64?
    public var fraction: Double? {
        guard let totalBytes, totalBytes > 0 else { return nil }
        return min(1, max(0, Double(bytesWritten) / Double(totalBytes)))
    }
    public init(bytesWritten: Int64, totalBytes: Int64?) { self.bytesWritten = bytesWritten; self.totalBytes = totalBytes }
}

/// Controls one transfer in this session. Pausing suspends it; cancelling discards what was received,
/// unless `keepPartial()` was called first (the app is quitting).
public final class FirmwareDownloadControl: @unchecked Sendable {
    private let lock = NSLock()
    private var task: URLSessionTask?
    private var paused = false
    private var finished = false
    private var keeps = false

    public init() {}

    public func keepPartial() { lock.lock(); keeps = true; lock.unlock() }
    var keepsPartial: Bool { lock.lock(); defer { lock.unlock() }; return keeps }

    @discardableResult public func setPaused(_ value: Bool) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard !finished, task?.state != .canceling, task?.state != .completed else { return false }
        guard paused != value else { return true }
        paused = value
        if let task {
            if value { task.suspend() } else { task.resume() }
        }
        return true
    }

    func start(_ task: URLSessionTask) {
        lock.lock(); defer { lock.unlock() }
        guard !finished else { task.cancel(); return }
        self.task = task
        if !paused { task.resume() }
    }

    /// Entre deux tentatives, la pause reste possible et s’applique à la suivante.
    func detach() { lock.lock(); task = nil; lock.unlock() }

    func finish() {
        lock.lock(); defer { lock.unlock() }
        finished = true
        task = nil
        paused = false
    }
}

public struct FirmwareDownloader: Sendable {
    private let configurationFactory: @Sendable () -> URLSessionConfiguration
    /// Attentes avant une nouvelle tentative, tant que la connexion ne redonne rien.
    private let retryDelays: [Double]
    public init() { configurationFactory = { .ephemeral }; retryDelays = [2, 5, 10, 20, 30] }
    init(retryDelays: [Double] = [], configurationFactory: @escaping @Sendable () -> URLSessionConfiguration) {
        self.configurationFactory = configurationFactory; self.retryDelays = retryDelays
    }
    public static func isAllowedDownloadURL(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "https", let host = url.host?.lowercased(),
              url.user == nil, url.password == nil, url.fragment == nil,
              url.port == nil || url.port == 443,
              host.unicodeScalars.allSatisfy({ CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789.-").contains($0) }) else { return false }
        return ["apple.com", "cdn-apple.com"].contains { host == $0 || host.hasSuffix("." + $0) }
    }
    public func download(_ firmware: FirmwareRelease, to directory: URL,
                         control: FirmwareDownloadControl = FirmwareDownloadControl(),
                         onReconnecting: @escaping @Sendable (Bool) -> Void = { _ in },
                         onTransferCompleted: @escaping @Sendable () -> Void = {},
                         onProgress: @escaping @Sendable (FirmwareDownloadProgress) -> Void) async throws -> URL {
        defer { control.finish() }
        guard Self.isAllowedDownloadURL(firmware.url), firmware.url.pathExtension.lowercased() == "ipsw" else {
            throw FirmwareTransferError.untrustedURL
        }
        guard firmware.fileSize > 0 else { throw FirmwareTransferError.invalidMetadata }
        let checksum = try FirmwareRelease.checksum(firmware.sha256, length: 64)
        let legacyChecksum = try FirmwareRelease.checksum(firmware.sha1, length: 40)
        guard directory.isFileURL else { throw FirmwareTransferError.invalidDestination }
        let scope = directory.startAccessingSecurityScopedResource()
        defer { if scope { directory.stopAccessingSecurityScopedResource() } }
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: directory.path, isDirectory: &isDirectory), isDirectory.boolValue else {
            throw FirmwareTransferError.invalidDestination
        }
        let partial = try PartialDownload(url: firmware.url, size: firmware.fileSize, in: directory)
        // Après l’ouverture : son verrou protège de la purge le téléchargement que l’on reprend, même ancien.
        PartialDownload.removeIdle(in: directory, all: false)
        var keep = false
        defer { partial.close(keep: keep) }
        // Un disque plein n’efface pas ce qui était déjà reçu, le temps de libérer de la place.
        keep = true
        try Self.requireSpace(firmware.fileSize - partial.received, available: Self.capacity(directory))
        keep = false
        let stageURL = partial.file
        do {
            try await transfer(firmware, partial: partial, control: control, onReconnecting: onReconnecting, onProgress: onProgress)
        } catch {
            keep = Task.isCancelled || error is CancellationError ? control.keepsPartial : Self.isResumable(error)
            throw error
        }
        // Fermer l’app pendant la vérification ne fait pas perdre un fichier entièrement reçu.
        defer { if Task.isCancelled { keep = control.keepsPartial } }
        control.finish()
        try Task.checkCancellation()
        onTransferCompleted()
        try Self.validateSize(at: stageURL, expected: firmware.fileSize)
        if let checksum {
            guard try await FirmwareInspector.sha256(stageURL) == checksum else { throw FirmwareTransferError.checksumMismatch }
        } else if let legacyChecksum {
            // Les anciens catalogues fournissent parfois uniquement une empreinte SHA-1.
            guard try await FirmwareInspector.sha1(stageURL) == legacyChecksum else { throw FirmwareTransferError.checksumMismatch }
        } else {
            // Sans empreinte publiée, le manifeste seul ne prouve pas l’intégrité des autres membres.
            let fingerprint = try FileFingerprint.read(stageURL)
            let archive = try await ProcessRunner().run(executable: "/usr/bin/unzip",
                arguments: ["-tqq", stageURL.path], timeout: 600, outputLimit: 1_048_576)
            guard archive.exitCode == 0, try FileFingerprint.read(stageURL) == fingerprint else {
                throw DeviceServiceError.invalidData(L("Le fichier IPSW est endommagé ou incomplet. Le téléchargement a été supprimé."))
            }
        }
        try Task.checkCancellation()
        return try Self.commit(stageURL: stageURL, directory: directory, suggestedName: firmware.url.lastPathComponent)
    }
    /// Plusieurs connexions au besoin : chacune continue le même fichier là où la précédente s’est arrêtée.
    private func transfer(_ firmware: FirmwareRelease, partial: PartialDownload, control: FirmwareDownloadControl,
                          onReconnecting: @escaping @Sendable (Bool) -> Void,
                          onProgress: @escaping @Sendable (FirmwareDownloadProgress) -> Void) async throws {
        var failures = 0, restarted = false, fullRestarts = 0
        while true {
            let offset = partial.received
            if offset > 0 { onProgress(FirmwareDownloadProgress(bytesWritten: offset, totalBytes: firmware.fileSize)) }
            if offset == firmware.fileSize { return }
            let delegate = FirmwareDownloadDelegate(partial: partial, offset: offset, expectedSize: firmware.fileSize, onProgress: { progress in
                onReconnecting(false)
                onProgress(progress)
            })
            let configuration = configurationFactory()
            configuration.httpShouldSetCookies = false; configuration.urlCache = nil
            configuration.timeoutIntervalForRequest = 60
            let session = URLSession(configuration: configuration, delegate: delegate, delegateQueue: nil)
            defer { session.invalidateAndCancel() }
            var request = URLRequest(url: firmware.url); request.setValue("identity", forHTTPHeaderField: "Accept-Encoding")
            if offset > 0 {
                request.setValue("bytes=\(offset)-", forHTTPHeaderField: "Range")
                request.setValue(partial.origin?.etag ?? partial.origin?.lastModified, forHTTPHeaderField: "If-Range")
            }
            do {
                try await withTaskCancellationHandler(operation: {
                    try Task.checkCancellation()
                    try await delegate.start(session: session, request: request, control: control)
                }, onCancel: { delegate.cancel() })
                return
            } catch {
                control.detach()
                try Task.checkCancellation()
                // Le fichier distant a changé, ou la suite est refusée : une seule reprise depuis le début.
                if offset > 0, !restarted, error is StalePartial || Self.isRangeRefusal(error) {
                    restarted = true
                    try partial.reset(); continue
                }
                guard Self.isTransient(error) else { throw error }
                // Un serveur qui renvoie tout depuis le début à chaque coupure ne finirait jamais.
                let received = partial.received
                if received < offset { fullRestarts += 1 }
                guard fullRestarts <= 3 else { throw error }
                // Au moins 1 Mio reçu pendant cet essai : la connexion fonctionne, le compteur repart.
                if received - (received < offset ? 0 : offset) >= 1_048_576 { failures = 0 }
                guard failures < retryDelays.count else { throw error }
                onReconnecting(true)
                try await Task.sleep(nanoseconds: UInt64(retryDelays[failures] * 1_000_000_000))
                failures += 1
            }
        }
    }

    private static func isRangeRefusal(_ error: Error) -> Bool {
        if case FirmwareTransferError.httpStatus(416) = error { return true }
        return false
    }
    /// Coupures passagères, pour lesquelles réessayer sans intervention a un sens.
    static func isTransient(_ error: Error) -> Bool {
        if case FirmwareTransferError.httpStatus(let status) = error { return [408, 429, 500, 502, 503, 504].contains(status) }
        guard let code = (error as? URLError)?.code else { return false }
        return [.networkConnectionLost, .timedOut, .notConnectedToInternet, .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed,
                .resourceUnavailable, .badServerResponse, .cannotParseResponse].contains(code)
    }
    /// Une réponse incorrecte invalide ce qui a été reçu ; une coupure ou un disque plein, non.
    static func isResumable(_ error: Error) -> Bool {
        if error is StalePartial { return false }
        if let error = error as? FirmwareTransferError {
            if case .httpStatus = error { return true }
            return false
        }
        return true
    }
    private static func capacity(_ url: URL) -> Int64? {
        let values = try? url.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey])
        // Some mounted filesystems report important-usage capacity as zero despite available space.
        return values?.volumeAvailableCapacityForImportantUsage.flatMap { $0 > 0 ? $0 : nil }
            ?? values?.volumeAvailableCapacity.map(Int64.init)
    }

    /// Une capacité inconnue ne bloque pas. Le reste à recevoir est écrit directement dans le dossier choisi.
    static func requireSpace(_ size: Int64, available: Int64?) throws {
        if let available, available >= 0, available < size { throw FirmwareTransferError.insufficientSpace }
    }

    static func validateSize(at url: URL, expected: Int64) throws {
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        guard attributes[.type] as? FileAttributeType == .typeRegular,
              (attributes[.size] as? NSNumber)?.int64Value == expected else { throw FirmwareTransferError.incompleteDownload }
    }
    static func commit(stageURL: URL, directory: URL, suggestedName: String) throws -> URL {
        let raw = URL(fileURLWithPath: suggestedName).deletingPathExtension().lastPathComponent
        let safe = String(raw.unicodeScalars.map { CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789,._-").contains($0) ? Character(String($0)) : "_" }.prefix(160))
        let base = safe.isEmpty || safe == "." || safe == ".." ? "Firmware" : safe
        // RENAME_EXCL makes the final rename atomically refuse replacement, even if another
        // download creates the destination between a filesystem check and this operation.
        for attempt in 0..<10 {
            let suffix = attempt == 0 ? "" : "-" + UUID().uuidString
            let destination = directory.appendingPathComponent(base + suffix + ".ipsw")
            if Darwin.renamex_np(stageURL.path, destination.path, UInt32(RENAME_EXCL)) == 0 { return destination }
            let code = errno
            if code == EEXIST { continue }
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(code), userInfo: [NSFilePathErrorKey: destination.path])
        }
        throw FirmwareTransferError.invalidDestination
    }
}

/// La réponse ne continue pas le fichier déjà reçu.
struct StalePartial: Error {}

/// Delegate callbacks are serialized by URLSession. The lock protects cancellation and the continuation.
final class FirmwareDownloadDelegate: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    private let lock = NSLock()
    private let partial: PartialDownload
    private let offset: Int64
    private let expectedSize: Int64
    private let onProgress: @Sendable (FirmwareDownloadProgress) -> Void
    private var task: URLSessionDataTask?
    private var continuation: CheckedContinuation<Void, Error>?
    private var failure: Error?
    // Utilisés uniquement dans les rappels, donc un à la fois.
    private var handle: FileHandle?
    private var received: Int64 = 0
    private var lastProgress = Date.distantPast

    init(partial: PartialDownload, offset: Int64, expectedSize: Int64, onProgress: @escaping @Sendable (FirmwareDownloadProgress) -> Void) {
        self.partial = partial; self.offset = offset; self.expectedSize = expectedSize; self.onProgress = onProgress
    }
    func start(session: URLSession, request: URLRequest, control: FirmwareDownloadControl) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            lock.lock()
            if let failure { lock.unlock(); continuation.resume(throwing: failure); return }
            self.continuation = continuation
            let transfer = session.dataTask(with: request); task = transfer
            lock.unlock()
            control.start(transfer)
        }
    }
    func cancel() { stop(CancellationError()) }
    private func stop(_ error: Error) {
        lock.lock(); if failure == nil { failure = error }; let current = task; lock.unlock()
        current?.cancel()
    }
    private var stopped: Bool { lock.lock(); defer { lock.unlock() }; return failure != nil }

    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        guard let url = request.url, FirmwareDownloader.isAllowedDownloadURL(url) else {
            stop(FirmwareTransferError.untrustedURL); completionHandler(nil); return
        }
        completionHandler(request)
    }
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse,
                    completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
        do {
            guard !stopped else { completionHandler(.cancel); return }
            guard let response = response as? HTTPURLResponse,
                  let url = response.url, FirmwareDownloader.isAllowedDownloadURL(url) else { throw FirmwareTransferError.untrustedURL }
            let start = try Self.startingOffset(response, offset: offset, size: expectedSize, origin: partial.origin)
            try? handle?.close(); handle = nil
            if start == 0 {
                try partial.reset()
                try partial.record(etag: response.value(forHTTPHeaderField: "ETag"), lastModified: response.value(forHTTPHeaderField: "Last-Modified"))
            }
            handle = try partial.open(at: start)
            received = start
            completionHandler(.allow)
        } catch { stop(error); completionHandler(.cancel) }
    }
    /// 200 : fichier complet depuis le début. 206 : uniquement la suite exacte du même fichier. Les serveurs
    /// d’Apple ignorent If-Range : l’identité du fichier est donc comparée ici, sans leur faire confiance.
    static func startingOffset(_ response: HTTPURLResponse, offset: Int64, size: Int64, origin: PartialDownload.Origin?) throws -> Int64 {
        func header(_ name: String) -> String? { response.value(forHTTPHeaderField: name) }
        if response.statusCode == 200 {
            if let length = header("Content-Length").flatMap({ Int64($0) }), length != size { throw FirmwareTransferError.incompleteDownload }
            return 0
        }
        guard response.statusCode == 206, offset > 0 else { throw FirmwareTransferError.httpStatus(response.statusCode) }
        let same = origin?.etag.map { $0 == header("ETag") } ?? origin?.lastModified.map { $0 == header("Last-Modified") } ?? false
        guard same, header("Content-Range") == "bytes \(offset)-\(size - 1)/\(size)" else { throw StalePartial() }
        return offset
    }
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        guard !stopped, let handle else { return }
        guard received + Int64(data.count) <= expectedSize else { stop(FirmwareTransferError.incompleteDownload); return }
        do { try handle.write(contentsOf: data) } catch { stop(error); return }
        received += Int64(data.count)
        let now = Date()
        guard received == expectedSize || now.timeIntervalSince(lastProgress) >= 0.1 else { return }
        lastProgress = now
        onProgress(FirmwareDownloadProgress(bytesWritten: received, totalBytes: expectedSize))
    }
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        var closing: Error?
        do { try handle?.close() } catch { closing = error }
        handle = nil
        lock.lock()
        let resultError = failure ?? error ?? closing ?? (received == expectedSize ? nil : FirmwareTransferError.incompleteDownload)
        let continuation = self.continuation; self.continuation = nil
        lock.unlock()
        if let resultError { continuation?.resume(throwing: resultError) }
        else { continuation?.resume(returning: ()) }
    }
}
