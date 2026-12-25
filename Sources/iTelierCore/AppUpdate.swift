import Foundation

/// Version publiée sur GitHub, plus récente que celle installée. Rien n’est téléchargé ni installé.
public struct AppUpdate: Equatable, Sendable {
    public let build: Int
    public let tag: String
    /// Page de la version, reconstruite à partir d’un nom vérifié, jamais reprise telle quelle de la réponse.
    public let page: URL

    /// Le nom de version est vérifié : lui seul entre dans l’adresse de la page.
    public init?(build: Int, tag: String) {
        guard tag.range(of: "^v[0-9][0-9A-Za-z.-]{0,40}$", options: .regularExpression) != nil,
              let page = URL(string: "https://github.com/byalmaz/iTelier/releases/tag/" + tag) else { return nil }
        self.build = build; self.tag = tag; self.page = page
    }

    static let source = URL(string: "https://api.github.com/repos/byalmaz/iTelier/releases?per_page=20")!
    static let limit = 2 * 1_024 * 1_024

    /// Les versions publiées sont des préversions : `releases/latest` ne les donne pas, la liste oui.
    /// Le numéro de build est lu dans le titre, « iTelier 0.2.0 — build 47 ».
    static func newest(in data: Data, newerThan current: Int) throws -> AppUpdate? {
        guard data.count <= limit, let releases = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            throw FirmwareTransferError.invalidMetadata
        }
        return releases.compactMap { release -> AppUpdate? in
            guard release["draft"] as? Bool != true,
                  let tag = release["tag_name"] as? String,
                  let name = release["name"] as? String,
                  let match = name.range(of: "\\bbuild [0-9]{1,6}\\b", options: .regularExpression),
                  let build = Int(name[match].dropFirst(6)), build > current else { return nil }
            return AppUpdate(build: build, tag: tag)
        }.max { $0.build < $1.build }
    }

    /// Requête anonyme : ni identifiant, ni version installée, ni cookie.
    public static func check(currentBuild: Int) async throws -> AppUpdate? {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpShouldSetCookies = false; configuration.urlCache = nil
        configuration.timeoutIntervalForRequest = 20; configuration.timeoutIntervalForResource = 30
        let session = URLSession(configuration: configuration, delegate: RefuseRedirects(), delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        var request = URLRequest(url: source)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("iTelier", forHTTPHeaderField: "User-Agent")
        // Sans valeur fixe, URLSession ajouterait les langues préférées de l’utilisateur.
        request.setValue("en", forHTTPHeaderField: "Accept-Language")
        let (data, response) = try await session.data(for: request)
        guard let status = (response as? HTTPURLResponse)?.statusCode else { throw FirmwareTransferError.invalidMetadata }
        guard status == 200 else { throw FirmwareTransferError.httpStatus(status) }
        return try newest(in: data, newerThan: currentBuild)
    }
}

private final class RefuseRedirects: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) { completionHandler(nil) }
}
