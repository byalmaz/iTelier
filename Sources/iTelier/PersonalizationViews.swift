import SwiftUI
import iTelierCore

/// Carte Personnalisation de Configuration : apparence en vignettes, langues par leur nom natif.
struct PersonalizationCard: View {
    @EnvironmentObject private var model: AppModel
    let replayTour: () -> Void

    var body: some View {
        Surface(padding: 18) {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L("Personnalisation")).font(.system(size: 15, weight: .medium))
                    Text(L("Choisissez l’apparence et la langue d’iTelier."))
                        .font(.system(size: 12)).foregroundStyle(Palette.secondary)
                }
                section(L("Apparence")) {
                    HStack(spacing: 12) {
                        ForEach(AppAppearance.allCases) { appearance in
                            AppearanceOption(appearance: appearance, selected: model.appearance == appearance) {
                                model.appearance = appearance
                            }
                        }
                    }
                }
                section(L("Langue")) {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                        ForEach(AppLanguage.allCases) { language in
                            LanguageOption(language: language, selected: model.language == language) {
                                model.language = language
                            }
                        }
                    }
                    // Un helper en cours garde sa langue : le changement attend la fin de l’opération.
                    .disabled(model.busy).opacity(model.busy ? 0.55 : 1)
                    Label(L("Les menus macOS suivent la langue choisie au prochain lancement."), systemImage: "info.circle")
                        .font(.system(size: 11)).foregroundStyle(Palette.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Rectangle().fill(Palette.line).frame(height: 1)
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L("Visite guidée")).font(.system(size: 13, weight: .medium))
                        Text(L("Retrouvez les fonctions principales d’iTelier en quelques étapes."))
                            .font(.system(size: 11)).foregroundStyle(Palette.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 12)
                    Button(action: replayTour) { Label(L("Revoir la visite guidée"), systemImage: "play.circle") }
                        .buttonStyle(QuietButtonStyle()).disabled(model.busy)
                }
            }
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Eyebrow(text: title)
            content()
        }
    }
}

private struct AppearanceOption: View {
    let appearance: AppAppearance
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 9) {
                AppearanceThumbnail(appearance: appearance)
                    .frame(height: 82)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Palette.line, lineWidth: 1))
                    .padding(3)
                    .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .strokeBorder(selected ? Palette.accent : Color.clear, lineWidth: 2))
                HStack(spacing: 5) {
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(selected ? Palette.accent : Palette.secondary.opacity(0.5))
                    Text(appearance.title).foregroundStyle(selected ? Palette.ink : Palette.secondary)
                }.font(.system(size: 12, weight: selected ? .semibold : .regular))
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(appearance.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Aperçu miniature de la fenêtre d’iTelier ; Système montre les deux thèmes côte à côte.
private struct AppearanceThumbnail: View {
    let appearance: AppAppearance

    var body: some View {
        switch appearance {
        case .dark: MiniWindow(dark: true)
        case .light: MiniWindow(dark: false)
        case .system: MiniWindow(dark: false).overlay(MiniWindow(dark: true).mask(DiagonalHalf()))
        }
    }
}

private struct DiagonalHalf: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + rect.width * 0.62, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.38, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// Couleurs fixes de la palette sombre ou claire, indépendantes de l’apparence active.
private struct MiniWindow: View {
    let dark: Bool

    private func color(_ hex: UInt32, _ opacity: Double = 1) -> Color {
        Color(.sRGB, red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255,
              blue: Double(hex & 255) / 255, opacity: opacity)
    }

    var body: some View {
        let ink = dark ? color(0xF7F4FC) : color(0x282237)
        let accent = dark ? color(0x43D6F1) : color(0x087E94)
        let card = dark ? color(0xFFFFFF, 0.11) : color(0xFFFFFF, 0.85)
        let line = dark ? color(0xFFFFFF, 0.16) : color(0x47375F, 0.14)
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 3) {
                    Circle().fill(color(0xFF5F57))
                    Circle().fill(color(0xFEBC2E))
                    Circle().fill(color(0x28C840))
                }.frame(height: 5)
                Capsule().fill(accent.opacity(0.9)).frame(width: 28, height: 5).padding(.top, 5)
                Capsule().fill(ink.opacity(0.22)).frame(width: 24, height: 4)
                Capsule().fill(ink.opacity(0.22)).frame(width: 18, height: 4)
                Spacer(minLength: 0)
            }
            .padding(7)
            .frame(width: 50, alignment: .leading)
            .frame(maxHeight: .infinity, alignment: .top)
            .background(dark ? color(0x130F25) : color(0xEAE6F2))
            VStack(alignment: .leading, spacing: 6) {
                Capsule().fill(ink.opacity(0.75)).frame(width: 46, height: 5)
                RoundedRectangle(cornerRadius: 5, style: .continuous).fill(card)
                    .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).strokeBorder(line, lineWidth: 0.5))
                    .overlay(alignment: .leading) {
                        HStack(spacing: 5) {
                            Circle().fill(accent).frame(width: 10, height: 10)
                            Capsule().fill(ink.opacity(0.3)).frame(width: 30, height: 4)
                        }.padding(.leading, 6)
                    }
                HStack(spacing: 5) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous).fill(card)
                    RoundedRectangle(cornerRadius: 4, style: .continuous).fill(color(0xFFD731)).frame(width: 24)
                }.frame(height: 14)
            }
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .background(LinearGradient(colors: dark ? [color(0x302652), color(0x1C1533)] : [color(0xEDE8F9), color(0xF5F3FA)],
                                   startPoint: .top, endPoint: .bottom))
        .accessibilityHidden(true)
    }
}

private struct LanguageOption: View {
    let language: AppLanguage
    let selected: Bool
    let action: () -> Void

    var body: some View {
        let detail = language.localizedName
        Button(action: action) {
            // Deux lignes : les noms longs (« Português (Brasil) », « Португальский (Бразилия) ») restent entiers.
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(language.title).font(.system(size: 13, weight: selected ? .semibold : .medium)).lineLimit(1)
                    if let detail {
                        Text(detail).font(.system(size: 11)).foregroundStyle(Palette.secondary).lineLimit(1)
                    }
                }
                Spacer(minLength: 6)
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 14))
                    .foregroundStyle(selected ? Palette.accent : Palette.secondary.opacity(0.45))
            }
            .padding(.horizontal, 12)
            .frame(height: 48)
            .background(selected ? Palette.accent.opacity(0.13) : Palette.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(selected ? Palette.accent.opacity(0.8) : Palette.line, lineWidth: selected ? 1.5 : 1))
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .help(detail ?? language.title)
        .accessibilityLabel(detail.map { language.title + ", " + $0 } ?? language.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
