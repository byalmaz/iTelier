import AppKit
import Foundation
import iTelierCore
import UniformTypeIdentifiers

/// Annonce d’une nouvelle version : une lecture par jour, désactivable, sans téléchargement ni installation.
extension AppModel {
    static var installedBuild: Int? { (Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String).flatMap(Int.init) }

    func checkForUpdateIfNeeded() async {
        guard checksForUpdates, !isDemo, !isCheckingForUpdate, let build = Self.installedBuild else { return }
        // La version trouvée hier reste annoncée après une réouverture.
        if availableUpdate == nil, let known = UserDefaults.standard.dictionary(forKey: "knownUpdate"),
           let number = known["build"] as? Int, number > build, number != UserDefaults.standard.integer(forKey: "dismissedUpdateBuild"),
           let tag = known["tag"] as? String { availableUpdate = AppUpdate(build: number, tag: tag) }
        let last = UserDefaults.standard.object(forKey: "lastUpdateCheck") as? Date
        // Une date future (horloge corrigée) ne bloque pas les vérifications suivantes.
        if let last, (0..<86_400).contains(Date().timeIntervalSince(last)) { return }
        // Une panne de réseau reste silencieuse ; pas de nouvel essai avant une heure.
        if let attempt = lastUpdateAttempt, (0..<3_600).contains(Date().timeIntervalSince(attempt)) { return }
        lastUpdateAttempt = Date(); isCheckingForUpdate = true
        defer { isCheckingForUpdate = false }
        _ = await checkForUpdate(manual: false)
    }

    /// Message pour la Configuration ; la bannière suit `availableUpdate`.
    @discardableResult func checkForUpdate(manual: Bool = true) async -> String {
        guard let build = Self.installedBuild else { return L("La version installée n’est pas connue.") }
        do {
            let update = try await AppUpdate.check(currentBuild: build)
            UserDefaults.standard.set(Date(), forKey: "lastUpdateCheck")
            UserDefaults.standard.set(update.map { ["build": $0.build, "tag": $0.tag] as [String: Any] }, forKey: "knownUpdate")
            // L’option a pu être désactivée pendant la requête.
            if manual || checksForUpdates && update?.build != UserDefaults.standard.integer(forKey: "dismissedUpdateBuild") { availableUpdate = update }
            return update.map { L("Une nouvelle version est disponible : build \($0.build).") } ?? L("iTelier est à jour.")
        } catch { return L("La vérification n’a pas abouti. Réessayez plus tard.") }
    }

    func dismissUpdate() {
        if let update = availableUpdate { UserDefaults.standard.set(update.build, forKey: "dismissedUpdateBuild") }
        availableUpdate = nil
    }
}

/// Rapport lisible à remettre à un client ou à un acheteur.
extension AppModel {
    func exportCheckPDF() {
        guard let report = currentReport else { return }
        let panel = NSSavePanel()
        panel.title = revealIdentifiers ? L("Exporter avec les identifiants") : L("Exporter le rapport masqué")
        panel.nameFieldStringValue = "iTelier-\(isDemo ? "exemple-" : "")rapport.pdf"
        panel.allowedContentTypes = [.pdf]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let document = CheckDocument(report: report, modelName: SystemDeviceArtwork.match(report.device)?.modelName ?? report.device.productType,
                                         sections: CheckCategory.displayOrder.map { ($0, $0.title) },
                                         revealIdentifiers: revealIdentifiers, demo: isDemo)
            try document.pdf().write(to: url, options: .atomic)
            addActivity(L("Rapport exporté"), revealIdentifiers ? L("L’export inclut les identifiants affichés.") : L("Les identifiants sont masqués dans l’export."), symbol: "square.and.arrow.up")
        } catch { reportFailure(error, operation: .idle) }
    }
}
