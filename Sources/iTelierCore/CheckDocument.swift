import CoreGraphics
import CoreText
import Foundation

public extension CheckStatus {
    var title: String {
        switch self {
        case .read: return L("Lu")
        case .verified: return L("Comparé")
        case .attention: return L("À examiner")
        case .unavailable: return L("Non exposé")
        case .unsupported: return L("Non pris en charge")
        case .readFailed: return L("Lecture échouée")
        case .manual: return L("Test manuel")
        }
    }
}
public extension ReferenceMatch {
    var title: String {
        switch self {
        case .same: return L("Identique")
        case .different: return L("Écart")
        case .unreadable: return L("Non comparable")
        case .initial: return L("Relevé initial")
        }
    }
}
public extension CheckItem {
    /// Valeur affichée à l’écran et dans le PDF ; masquée tant que les identifiants ne sont pas demandés.
    func displayedValue(revealIdentifiers: Bool) -> String {
        if let actual {
            guard !actual.isEmpty else { return L("Indisponible") }
            return sensitive && !revealIdentifiers ? "••••••••" : actual
        }
        switch status {
        case .readFailed: return L("Lecture échouée")
        case .unsupported: return L("Non pris en charge")
        case .manual: return L("Sur l’appareil")
        case .attention: return L("Valeurs divergentes")
        default: return L("Non exposé")
        }
    }
}

/// Contenu du rapport de vérification à remettre : ce qui a été lu, sans note ni certification.
public struct CheckDocument: Sendable {
    struct Row: Sendable { let title: String; let value: String; let reference: String?; let result: String; let needsAttention: Bool }
    struct Section: Sendable { let title: String; let rows: [Row] }

    let title: String
    let subtitle: String
    let facts: [Row]
    let sections: [Section]
    let notes: [String]
    let rightToLeft: Bool
    let language: String

    /// Le nom choisi par le propriétaire de l’appareil n’y figure jamais.
    public init(report: DiagnosticReport, modelName: String, sections groups: [(category: CheckCategory, title: String)],
                revealIdentifiers: Bool, demo: Bool) {
        func fact(_ title: String, _ value: String?) -> Row {
            Row(title: title, value: value.flatMap { $0.isEmpty ? nil : $0 } ?? L("Indisponible"), reference: nil, result: "", needsAttention: false)
        }
        let language = AppLocalization.language, rightToLeft = language == "ar"
        self.language = language; self.rightToLeft = rightToLeft
        // Une adresse comme 02:00:00:de:00:01 serait réordonnée dans un paragraphe arabe : la valeur lue garde son sens.
        // CoreText ignore ces repères Unicode : `Layout.string` les remplace par son propre attribut.
        func literal(_ value: String) -> String { rightToLeft ? "\u{202A}" + value.prefix(400) + "\u{202C}" : String(value.prefix(400)) }
        title = L("Rapport de vérification")
        subtitle = report.date.formatted(Date.FormatStyle(date: .long, time: .shortened, locale: AppLocalization.locale))
        facts = [
            fact(L("Modèle"), modelName == report.device.productType ? modelName : "\(modelName) (\(report.device.productType))"),
            fact(L("Version du système"), report.device.osVersion.map(literal)),
            fact(L("Numéro de série"), report.device.serialNumber.map { revealIdentifiers ? literal($0) : "••••••••" })
        ]
        sections = groups.compactMap { group in
            let rows = report.items.filter { $0.category == group.category }.map { item -> Row in
                let value = item.displayedValue(revealIdentifiers: revealIdentifiers)
                return Row(title: AppLocalization.label(item.title), value: value == item.actual ? literal(value) : value,
                    reference: item.expected.map { item.sensitive && !revealIdentifiers ? "••••••••" : literal($0) },
                    result: item.referenceMatch?.title ?? item.status.title,
                    needsAttention: item.status == .attention || item.status == .readFailed || item.referenceMatch == .different)
            }
            return rows.isEmpty ? nil : Section(title: group.title, rows: rows)
        }
        notes = (demo ? [L("Exemple : ces valeurs ne proviennent pas d’un appareil réel.")] : [])
            + [L("Une valeur lue ne prouve pas l’origine d’une pièce. Une référence absente reste absente : aucun score d’authenticité n’est calculé."),
               L("Lecture locale. Les contrôles indisponibles ne valent pas validation. Aucune certification d’authenticité.")]
            + (revealIdentifiers ? [] : [L("Les identifiants de l’appareil sont masqués dans ce document.")])
    }

    /// PDF A4 en texte réel, donc sélectionnable, dans les dix langues.
    public func pdf() throws -> Data {
        // Premier passage sans sortie, pour numéroter « 1 / 3 ».
        let pages = Layout(document: self, context: nil, pageCount: 0).run()
        let data = NSMutableData()
        var box = CGRect(x: 0, y: 0, width: Layout.width, height: Layout.height)
        let info = [kCGPDFContextTitle: title, kCGPDFContextCreator: "iTelier"] as CFDictionary
        guard let consumer = CGDataConsumer(data: data), let context = CGContext(consumer: consumer, mediaBox: &box, info) else {
            throw DeviceServiceError.invalidData(L("Le document PDF n’a pas pu être créé."))
        }
        _ = Layout(document: self, context: context, pageCount: pages).run()
        context.closePDF()
        return data as Data
    }
}

/// Mise en page de haut en bas ; `y` descend. Sans contexte, elle ne fait que compter les pages.
final class Layout {
    static let width: CGFloat = 595, height: CGFloat = 842
    private static let margin: CGFloat = 44, bottom: CGFloat = 60
    private let document: CheckDocument
    private let context: CGContext?
    private let pageCount: Int
    private var page = 0
    private var y: CGFloat = 0

    private static func color(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat) -> CGColor { CGColor(srgbRed: red, green: green, blue: blue, alpha: 1) }
    private let ink = color(0.10, 0.12, 0.16), muted = color(0.40, 0.43, 0.49), line = color(0.86, 0.87, 0.90)
    private let accent = color(0.10, 0.36, 0.72), amber = color(0.67, 0.36, 0.02)

    init(document: CheckDocument, context: CGContext?, pageCount: Int) {
        self.document = document; self.context = context; self.pageCount = pageCount
    }

    private var content: CGFloat { Self.width - 2 * Self.margin }

    func run() -> Int {
        beginPage()
        text(document.title, size: 24, x: 0, width: content, color: ink, advance: true)
        y += 4
        text(document.subtitle, size: 11, x: 0, width: content, color: muted, advance: true)
        y += 18
        for fact in document.facts { row(fact) }
        for section in document.sections {
            // Un titre ne reste jamais seul en bas de page.
            reserve(70)
            y += 22
            text(section.title, size: 13, bold: true, x: 0, width: content, color: accent, advance: true)
            y += 6
            for item in section.rows { row(item) }
        }
        y += 22
        for note in document.notes {
            reserve(measure(string(note, size: 9, bold: false, color: muted), width: content))
            text(note, size: 9, x: 0, width: content, color: muted, advance: true)
            y += 5
        }
        endPage()
        return page
    }

    private func row(_ row: CheckDocument.Row) {
        let gap: CGFloat = 14, titleWidth = content * 0.38, resultWidth: CGFloat = row.result.isEmpty ? 0 : 96
        let valueWidth = content - titleWidth - resultWidth - gap * (row.result.isEmpty ? 1 : 2)
        let title = string(row.title, size: 10, bold: false, color: muted)
        let value = string(row.value, size: 10, bold: false, color: ink)
        let result = string(row.result, size: 9, bold: row.needsAttention, color: row.needsAttention ? amber : muted)
        let reference = row.reference.map { string(L("Référence") + " : " + $0, size: 8.5, bold: false, color: muted) }
        let valueHeight = measure(value, width: valueWidth)
        let referenceHeight = reference.map { measure($0, width: valueWidth) + 2 } ?? 0
        let height = max(measure(title, width: titleWidth), valueHeight + referenceHeight, measure(result, width: max(resultWidth, 1)))
        reserve(height + 12)
        rule()
        y += 6
        draw(title, x: 0, width: titleWidth, at: y)
        draw(value, x: titleWidth + gap, width: valueWidth, at: y)
        if let reference { draw(reference, x: titleWidth + gap, width: valueWidth, at: y + valueHeight + 2) }
        if resultWidth > 0 { draw(result, x: content - resultWidth, width: resultWidth, at: y) }
        y += height + 6
    }

    // MARK: - Pages

    private func beginPage() {
        page += 1; y = Self.margin
        context?.beginPDFPage(nil)
    }
    private func endPage() {
        let footer = Self.height - 38
        draw(string("iTelier", size: 9, bold: true, color: muted), x: 0, width: content / 2, at: footer)
        let number = string("\(page) / \(pageCount)", size: 9, bold: false, color: muted)
        let width = min(content / 2, CGFloat(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(number), nil, nil, nil)) + 2)
        draw(number, x: content - width, width: width, at: footer)
        context?.endPDFPage()
    }
    private func reserve(_ height: CGFloat) {
        guard y + height > Self.height - Self.bottom else { return }
        endPage(); beginPage()
    }

    // MARK: - Dessin

    private func rule() {
        guard let context else { return }
        context.setStrokeColor(line); context.setLineWidth(0.5)
        context.move(to: CGPoint(x: Self.margin, y: Self.height - y))
        context.addLine(to: CGPoint(x: Self.width - Self.margin, y: Self.height - y))
        context.strokePath()
    }
    private func text(_ value: String, size: CGFloat, bold: Bool = false, x: CGFloat, width: CGFloat, color: CGColor, advance: Bool) {
        let value = string(value, size: size, bold: bold, color: color)
        draw(value, x: x, width: width, at: y)
        if advance { y += measure(value, width: width) }
    }
    func string(_ value: String, size: CGFloat, bold: Bool, color: CGColor) -> NSAttributedString {
        // La police système choisit d’elle-même les glyphes chinois, arabes, hindis ou bengalis.
        let font = CTFontCreateUIFontForLanguage(bold ? .emphasizedSystem : .system, size, document.language as CFString)
            ?? CTFontCreateWithName("Helvetica" as CFString, size, nil)
        var direction: CTWritingDirection = document.rightToLeft ? .rightToLeft : .leftToRight
        var alignment: CTTextAlignment = document.rightToLeft ? .right : .left
        let style = withUnsafePointer(to: &direction) { direction in
            withUnsafePointer(to: &alignment) { alignment in
                CTParagraphStyleCreate([
                    CTParagraphStyleSetting(spec: .baseWritingDirection, valueSize: MemoryLayout<CTWritingDirection>.size, value: direction),
                    CTParagraphStyleSetting(spec: .alignment, valueSize: MemoryLayout<CTTextAlignment>.size, value: alignment)
                ], 2)
            }
        }
        let text = NSMutableAttributedString(string: value, attributes: [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
            NSAttributedString.Key(kCTParagraphStyleAttributeName as String): style
        ])
        let raw = text.string as NSString
        let start = raw.range(of: "\u{202A}"), end = raw.range(of: "\u{202C}", options: .backwards)
        if start.location != NSNotFound, end.location != NSNotFound, end.location > start.location {
            // De gauche à droite, imposé caractère par caractère sauf si la valeur contient elle-même de l’arabe.
            let range = NSRange(location: start.location + 1, length: end.location - start.location - 1)
            let arabic = raw.substring(with: range).unicodeScalars.contains { (0x0590...0x08FF).contains($0.value) || (0xFB1D...0xFEFC).contains($0.value) }
            let format = arabic ? kCTWritingDirectionEmbedding : kCTWritingDirectionOverride
            text.addAttribute(NSAttributedString.Key(kCTWritingDirectionAttributeName as String),
                              value: [NSNumber(value: Int(CTWritingDirection.leftToRight.rawValue) | format)], range: range)
            text.deleteCharacters(in: end); text.deleteCharacters(in: start)
        }
        return text
    }
    private func measure(_ value: NSAttributedString, width: CGFloat) -> CGFloat {
        guard value.length > 0 else { return 0 }
        let setter = CTFramesetterCreateWithAttributedString(value)
        let size = CTFramesetterSuggestFrameSizeWithConstraints(setter, CFRange(), nil, CGSize(width: width, height: .greatestFiniteMagnitude), nil)
        return ceil(size.height) + 1
    }
    /// `x` part du début de la ligne : à gauche, ou à droite en arabe.
    private func draw(_ value: NSAttributedString, x: CGFloat, width: CGFloat, at top: CGFloat) {
        guard let context, value.length > 0 else { return }
        let height = measure(value, width: width)
        let left = Self.margin + (document.rightToLeft ? content - x - width : x)
        let path = CGPath(rect: CGRect(x: left, y: Self.height - top - height, width: width, height: height), transform: nil)
        context.textMatrix = .identity
        CTFrameDraw(CTFramesetterCreateFrame(CTFramesetterCreateWithAttributedString(value), CFRange(), path, nil), context)
    }
}
