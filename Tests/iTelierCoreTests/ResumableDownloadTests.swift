import Foundation
import XCTest
@testable import iTelierCore

/// Reprise d’un IPSW après une coupure : même fichier, suite exacte, contrôle final complet.
final class ResumableDownloadTests: XCTestCase {
    private let payload = Data("0123456789".utf8)
    // SHA-1 de « 0123456789 ».
    private let sha1 = "87acec17cd9dcd20a716cc2cf67417b71c8a7016"

    func testInterruptedDownloadContinuesInANewSession() async throws {
        try await scenario { directory in
            await self.expectFailure(directory, [.partial(4)])
            XCTAssertEqual(FirmwareDownloader.interruptedSize(in: directory), 4)
            let file = try await self.download(directory, [.rest()])
            XCTAssertEqual(try Data(contentsOf: file), self.payload)
            XCTAssertEqual(ScriptedServer.ranges, ["bytes=4-"])
            XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: directory.path), ["fixture.ipsw"])
        }
    }

    func testConnectionLossIsRetriedAutomatically() async throws {
        try await scenario { directory in
            let file = try await self.download(directory, [.partial(3), .rest(dropAfter: 2), .rest()], retries: 2)
            XCTAssertEqual(try Data(contentsOf: file), self.payload)
            XCTAssertEqual(ScriptedServer.ranges, [nil, "bytes=3-", "bytes=5-"])
        }
    }

    func testChangedRemoteFileRestartsFromTheBeginning() async throws {
        for answer in [Answer.rest(etag: "\"autre\""), .rest(shift: 1), .status(416)] {
            try await scenario { directory in
                await self.expectFailure(directory, [.partial(4)])
                let file = try await self.download(directory, [answer, .full(etag: "\"autre\"")])
                XCTAssertEqual(try Data(contentsOf: file), self.payload)
                XCTAssertEqual(ScriptedServer.ranges, ["bytes=4-", nil])
            }
        }
    }

    func testOldPartialIsResumedInsteadOfPurged() async throws {
        try await scenario { directory in
            await self.expectFailure(directory, [.partial(4)])
            guard let name = try FileManager.default.contentsOfDirectory(atPath: directory.path).first else { return XCTFail("Rien à reprendre.") }
            try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -30 * 86_400)],
                                                  ofItemAtPath: directory.appendingPathComponent(name + "/firmware.ipsw").path)
            _ = try await self.download(directory, [.rest()])
            XCTAssertEqual(ScriptedServer.ranges, ["bytes=4-"])
        }
    }

    func testServerIgnoringTheRangeSendsTheWholeFile() async throws {
        try await scenario { directory in
            await self.expectFailure(directory, [.partial(4)])
            let file = try await self.download(directory, [.full()])
            XCTAssertEqual(try Data(contentsOf: file), self.payload)
        }
    }

    func testDamagedPartialIsRejectedAndRemoved() async throws {
        try await scenario { directory in
            await self.expectFailure(directory, [.partial(4)])
            guard let name = try FileManager.default.contentsOfDirectory(atPath: directory.path).first else { return XCTFail("Rien à reprendre.") }
            try Data("XXXX".utf8).write(to: directory.appendingPathComponent(name + "/firmware.ipsw"))
            await self.expectFailure(directory, [.rest()])
            XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: directory.path), [])
        }
    }

    func testUnverifiableOrForbiddenAnswersKeepNothing() async throws {
        try await scenario { directory in
            // Sans identité du fichier, une suite ne serait pas vérifiable.
            await self.expectFailure(directory, [.partial(4, etag: "W/\"faible\"")])
            XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: directory.path), [])
        }
    }

    func testCancellingDiscardsAndQuittingKeeps() async throws {
        for keeps in [false, true] {
            try await scenario { directory in
                let control = FirmwareDownloadControl()
                ScriptedServer.answers = [.partial(4, stall: true)]; ScriptedServer.ranges = []
                let downloader = self.downloader(retries: 0), release = self.release
                let task = Task { try await downloader.download(release, to: directory, control: control) { _ in } }
                func written() -> Int64 {
                    let names = (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
                    return names.first.flatMap { try? FileManager.default.attributesOfItem(atPath: directory.path + "/" + $0 + "/firmware.ipsw")[.size] as? Int64 } ?? 0
                }
                for _ in 0..<200 where written() < 4 { try await Task.sleep(nanoseconds: 10_000_000) }
                XCTAssertEqual(written(), 4)
                // Un transfert actif n’est pas présenté comme interrompu.
                XCTAssertEqual(FirmwareDownloader.interruptedSize(in: directory), 0)
                if keeps { control.keepPartial() }
                task.cancel()
                do { _ = try await task.value; XCTFail("Le téléchargement devait s’arrêter.") } catch {}
                XCTAssertEqual(FirmwareDownloader.interruptedSize(in: directory), keeps ? 4 : 0)
            }
        }
    }

    // MARK: - Transport simulé

    private func scenario(_ body: @escaping (URL) async throws -> Void) async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).resolvingSymlinksInPath()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        ScriptedServer.payload = payload
        try await body(directory)
    }
    private func expectFailure(_ directory: URL, _ answers: [Answer]) async {
        do { _ = try await download(directory, answers); XCTFail("Une erreur était attendue.") } catch {}
    }
    private func download(_ directory: URL, _ answers: [Answer], retries: Int = 0) async throws -> URL {
        ScriptedServer.answers = answers; ScriptedServer.ranges = []
        return try await downloader(retries: retries).download(release, to: directory) { _ in }
    }
    private func downloader(retries: Int) -> FirmwareDownloader {
        FirmwareDownloader(retryDelays: Array(repeating: 0.01, count: retries)) {
            let configuration = URLSessionConfiguration.ephemeral
            configuration.protocolClasses = [ScriptedServer.self]
            return configuration
        }
    }
    private var release: FirmwareRelease {
        FirmwareRelease(identifier: "iPhone14,2", version: "18.0", buildID: "22A3354", url: URL(string: "https://updates.cdn-apple.com/fixture.ipsw")!,
                        fileSize: 10, signed: true, sha256: nil, sha1: sha1)
    }
}

private struct Answer {
    var status = 200, etag = "\"v1\"", dropAfter: Int?, stall = false, shift = 0
    static func full(etag: String = "\"v1\"") -> Answer { Answer(etag: etag) }
    static func partial(_ count: Int, etag: String = "\"v1\"", stall: Bool = false) -> Answer { Answer(etag: etag, dropAfter: count, stall: stall) }
    static func rest(etag: String = "\"v1\"", dropAfter: Int? = nil, shift: Int = 0) -> Answer { Answer(status: 206, etag: etag, dropAfter: dropAfter, shift: shift) }
    static func status(_ code: Int) -> Answer { Answer(status: code) }
}

private final class ScriptedServer: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var payload = Data()
    nonisolated(unsafe) static var answers: [Answer] = []
    nonisolated(unsafe) static var ranges: [String?] = []
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        let range = request.value(forHTTPHeaderField: "Range")
        Self.ranges.append(range)
        guard !Self.answers.isEmpty else { client?.urlProtocol(self, didFailWithError: URLError(.badURL)); return }
        let answer = Self.answers.removeFirst()
        var headers = ["ETag": answer.etag, "Content-Type": "application/octet-stream"], body = Self.payload
        if answer.status == 206, let start = range.flatMap({ Int($0.dropFirst(6).dropLast()) }) {
            body = Self.payload.dropFirst(start + answer.shift)
            headers["Content-Range"] = "bytes \(start + answer.shift)-\(Self.payload.count - 1)/\(Self.payload.count)"
        }
        headers["Content-Length"] = String(body.count)
        client?.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: answer.status, httpVersion: "HTTP/1.1", headerFields: headers)!, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(answer.dropAfter.map { body.prefix($0) } ?? body))
        if answer.stall { return }
        if answer.dropAfter != nil {
            // Laisser les octets arriver avant la coupure, comme sur une vraie connexion.
            let client = self.client
            let timer = Timer(timeInterval: 0.05, repeats: false) { _ in client?.urlProtocol(self, didFailWithError: URLError(.networkConnectionLost)) }
            RunLoop.current.add(timer, forMode: .common)
        } else { client?.urlProtocolDidFinishLoading(self) }
    }
    override func stopLoading() {}
}
