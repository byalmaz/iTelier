import Foundation

/// Observation du déverrouillage, confirmée sur l’appareil par son utilisateur.
/// Aucun résultat fonctionnel n’est déduit des identifiants des composants.
public enum FaceIDTestResult: String, Sendable {
    case unlocked, failed, notConfigured
}

public struct FaceIDComponentReading: Identifiable, Sendable {
    public let id: String
    public let title: String
    public let identifier: String?
    public let status: CheckStatus
    public let source: String?
}

/// Session locale au panneau de test ; elle ne modifie pas le rapport diagnostique.
public struct FaceIDTest: Sendable {
    public enum Phase: Sendable { case ready, testing, completed }

    public let device: DeviceSnapshot
    public let sensor: BiometricSensor
    public let components: [FaceIDComponentReading]
    public private(set) var phase: Phase = .ready
    public private(set) var result: FaceIDTestResult?

    /// iPhone à Touch ID : SE, iPhone Duo et modèles antérieurs à l’iPhone X. Les autres iPhone utilisent Face ID.
    static let touchIDiPhones: Set<String> = [
        "iPhone6,1", "iPhone6,2", "iPhone7,1", "iPhone7,2", "iPhone8,1", "iPhone8,2", "iPhone8,4",
        "iPhone9,1", "iPhone9,2", "iPhone9,3", "iPhone9,4", "iPhone10,1", "iPhone10,2", "iPhone10,4", "iPhone10,5",
        "iPhone12,8", "iPhone14,6", "iPhone19,4"
    ]

    /// iPad à Touch ID connus. Un modèle absent garde Face ID par défaut, corrigé par la lecture du pilote.
    static let touchIDiPads: Set<String> = [
        "iPad4,7", "iPad4,8", "iPad4,9", "iPad5,1", "iPad5,2", "iPad5,3", "iPad5,4",
        "iPad6,3", "iPad6,4", "iPad6,7", "iPad6,8", "iPad6,11", "iPad6,12",
        "iPad7,1", "iPad7,2", "iPad7,3", "iPad7,4", "iPad7,5", "iPad7,6", "iPad7,11", "iPad7,12",
        "iPad11,1", "iPad11,2", "iPad11,3", "iPad11,4", "iPad11,6", "iPad11,7", "iPad12,1", "iPad12,2",
        "iPad13,1", "iPad13,2", "iPad13,16", "iPad13,17", "iPad13,18", "iPad13,19",
        "iPad14,1", "iPad14,2", "iPad14,8", "iPad14,9", "iPad14,10", "iPad14,11",
        "iPad15,3", "iPad15,4", "iPad15,5", "iPad15,6", "iPad15,7", "iPad15,8", "iPad16,1", "iPad16,2",
        "iPad16,8", "iPad16,9", "iPad16,10", "iPad16,11"
    ]

    /// Capteur lu par le Check (pilote AppleMesa) ; à défaut, déduit des modèles à Touch ID connus.
    public static func sensor(for device: DeviceSnapshot, report: DiagnosticReport?) -> BiometricSensor {
        if let report, report.device.id == device.id,
           report.items.contains(where: { $0.id == "biometric-sensor" && $0.actual == "Touch ID" }) { return .touchID }
        return touchIDiPhones.union(touchIDiPads).contains(device.productType) ? .touchID : .faceID
    }

    public init(report: DiagnosticReport) {
        device = report.device
        sensor = Self.sensor(for: report.device, report: report)
        // Touch ID n’expose aucun identifiant de composant par ces protocoles.
        components = sensor == .touchID ? [] : [
            ("ir-camera-serial", "Caméra infrarouge"),
            ("projector-serial", "Projecteur de points"),
            ("proximity-sensor-serial", "Capteur de proximité")
        ].map { id, title in
            let items = report.items.filter { $0.id == id }
            let identifiers = Set(items.compactMap { item -> String? in
                guard item.status == .read || item.status == .verified else { return nil }
                return DiagnosticReading.serial(item.actual)
            })
            let conflicted = identifiers.count > 1 || items.contains { $0.status == .attention }
            let identifier = conflicted ? nil : identifiers.first
            let status: CheckStatus
            if conflicted { status = .attention }
            else if identifier != nil { status = .read }
            else if items.contains(where: { $0.status == .readFailed }) { status = .readFailed }
            else if !items.isEmpty && items.allSatisfy({ $0.status == .unsupported }) { status = .unsupported }
            else { status = .unavailable }
            return FaceIDComponentReading(id: id, title: title, identifier: identifier, status: status,
                source: items.compactMap(\.source).filter { !$0.isEmpty }.joined(separator: " · "))
        }
    }

    public static func supportsGuidedTest(_ device: DeviceSnapshot) -> Bool {
        device.mode == .normal && (device.productType.hasPrefix("iPhone") || device.productType.hasPrefix("iPad"))
    }

    /// Un changement d’appareil, de mode ou d’identité invalide la session en cours.
    public func matches(_ current: DeviceSnapshot?) -> Bool {
        guard let current, Self.supportsGuidedTest(current), current.id == device.id,
              current.productType == device.productType else { return false }
        if let expectedECID = DeviceParser.normalizedECID(device.ecid) {
            return DeviceParser.normalizedECID(current.ecid) == expectedECID
        }
        return true
    }

    @discardableResult public mutating func begin(on current: DeviceSnapshot?) -> Bool {
        guard matches(current) else { return false }
        result = nil
        phase = .testing
        return true
    }

    @discardableResult public mutating func confirm(_ observation: FaceIDTestResult, on current: DeviceSnapshot?) -> Bool {
        guard phase == .testing, matches(current) else { return false }
        result = observation
        phase = .completed
        return true
    }
}
