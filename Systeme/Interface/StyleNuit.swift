// Le style commun des fenêtres de B (fiche, réglages) : la même nuit indigo que l'écran d'accueil
// de A, avec peu de bruit : un fond, des panneaux à lignes, un seul accent, des contrôles lisibles.
// Les contrôles gardent leur rôle pour VoiceOver (interrupteur, choix sélectionné).

import AppKit
import SwiftUI

enum StyleNuit {
    // MARK: Couleurs (reprises de `Nuit` dans `FenetreAccueil.swift`)
    static let ciel = Color(red: 0.141, green: 0.118, blue: 0.294)
    static let fond = Color(red: 0.106, green: 0.114, blue: 0.227)
    static let panneau = Color(red: 0.157, green: 0.165, blue: 0.314)
    static let relief = Color(red: 0.227, green: 0.216, blue: 0.400)
    static let texte = Color(red: 0.949, green: 0.941, blue: 1.0)
    static let doux = Color(red: 0.690, green: 0.675, blue: 0.820)
    static let filet = Color.white.opacity(0.08)
    /// L'accent des fenêtres sans créature (réglages, menus) : un violet clair qui s'allume sur le ciel indigo.
    static let accent = Color(red: 0.63, green: 0.58, blue: 1.0)
    /// Pour un avertissement (jamais pour un réglage).
    static let alerte = Color(red: 1.0, green: 0.78, blue: 0.45)
    static let danger = Color(red: 1, green: 0.52, blue: 0.54)
    /// Un nombre qui attend : mots à lire, demandes d'amis.
    static let pastille = Color(red: 0.85, green: 0.21, blue: 0.29)

    // MARK: Mesures
    static let rayonPanneau: CGFloat = 14
    static let rayonControle: CGFloat = 9
    static let margeFenetre: CGFloat = 28

    // MARK: Textes
    static func police(_ taille: CGFloat, _ graisse: Font.Weight = .regular) -> Font {
        .system(size: taille, weight: graisse, design: .rounded)
    }

    static func couleur(_ teinte: Couleur.Teinte) -> Color {
        let (r, v, b) = teinte.rvb
        return Color(red: r, green: v, blue: b)
    }

    /// Le texte posé sur une couleur vive : sombre sur les teintes claires, blanc sur les foncées.
    static func texteSur(_ couleur: Color) -> Color {
        let c = NSColor(couleur).usingColorSpace(.sRGB) ?? .gray
        let luminance = 0.2126 * c.redComponent + 0.7152 * c.greenComponent + 0.0722 * c.blueComponent
        return luminance > 0.45 ? fond : .white
    }

    /// Héberge une vue dans une fenêtre de taille fixe : c'est la fenêtre qui décide de sa taille, pas la vue.
    static func contenu<V: View>(_ vue: V) -> NSHostingView<V> {
        let h = NSHostingView(rootView: vue)
        h.sizingOptions = []
        return h
    }

    /// Barre de titre transparente, mode sombre, fond déplaçable : les trois boutons flottent sur la nuit.
    static func configurerFenetre(_ fenetre: NSWindow, taille: CGSize) {
        // Le contenu couvre toute la fenêtre (sous la barre de titre) : la fenêtre a exactement la taille de la vue.
        fenetre.setFrame(CGRect(origin: fenetre.frame.origin, size: taille), display: false)
        fenetre.titlebarAppearsTransparent = true
        fenetre.titleVisibility = .hidden
        fenetre.appearance = NSAppearance(named: .darkAqua)
        fenetre.isMovableByWindowBackground = true
        fenetre.backgroundColor = NSColor(red: 0.106, green: 0.114, blue: 0.227, alpha: 1)
    }
}

/// « Réduire les animations » de macOS : les vues apparaissent en fondu, sans glisser ni rebondir.
enum Mouvement {
    static var reduit: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
    static func doux(_ animation: Animation) -> Animation { reduit ? .easeOut(duration: 0.15) : animation }
}

// MARK: - Panneau

/// Un bloc à fond légèrement relevé. Les lignes d'un même panneau sont séparées par un filet.
struct PanneauNuit<Contenu: View>: View {
    var rayon: CGFloat = StyleNuit.rayonPanneau
    @ViewBuilder let contenu: () -> Contenu

    var body: some View {
        VStack(alignment: .leading, spacing: 0, content: contenu)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(StyleNuit.panneau.opacity(0.82), in: RoundedRectangle(cornerRadius: rayon))
            .overlay(RoundedRectangle(cornerRadius: rayon).strokeBorder(StyleNuit.filet, lineWidth: 1))
    }
}

/// Un filet fin entre deux lignes d'un panneau.
struct FiletNuit: View {
    var body: some View {
        Rectangle().fill(StyleNuit.filet).frame(height: 1)
    }
}

/// Le titre d'une section, au-dessus d'un panneau.
struct TitreSection: View {
    let texte: String
    init(_ texte: String) { self.texte = texte }

    var body: some View {
        Text(texte.uppercased())
            .font(StyleNuit.police(10.5, .bold))
            .tracking(0.9)
            .foregroundStyle(StyleNuit.doux)
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Contrôles

/// Interrupteur : une pilule qui s'allume dans la couleur d'accent. Toute la ligne est cliquable.
struct InterrupteurNuit: ToggleStyle {
    var accent: Color = StyleNuit.accent

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 12) {
            configuration.label
            Spacer(minLength: 8)
            ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                Capsule()
                    .fill(configuration.isOn ? accent : StyleNuit.relief.opacity(0.9))
                    .frame(width: 36, height: 21)
                Circle()
                    .fill(.white)
                    .frame(width: 15, height: 15)
                    .padding(3)
                    .shadow(color: .black.opacity(0.25), radius: 1.5, y: 1)
            }
            .animation(.spring(response: 0.25, dampingFraction: 0.8), value: configuration.isOn)
        }
        .contentShape(Rectangle())
        .onTapGesture { configuration.isOn.toggle() }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityValue(configuration.isOn ? "activé" : "désactivé")
    }
}

/// Un choix parmi quelques-uns (rythme, heure de coucher, onglets) : des segments dans une rainure.
struct SelecteurNuit<Valeur: Hashable>: View {
    @Binding var choix: Valeur
    let options: [(valeur: Valeur, titre: String)]
    var accent: Color = StyleNuit.accent
    var icones: [Valeur: String] = [:]
    /// Un petit compte à côté du titre (demandes d'amis).
    var pastilles: [Valeur: Int] = [:]
    var taille: CGFloat = 12

    var body: some View {
        HStack(spacing: 3) {
            ForEach(options, id: \.valeur) { option in
                let actif = option.valeur == choix
                Button {
                    withAnimation(.easeOut(duration: 0.15)) { choix = option.valeur }
                } label: {
                    HStack(spacing: 6) {
                        if let icone = icones[option.valeur] {
                            Image(systemName: icone).font(.system(size: taille, weight: .semibold))
                        }
                        Text(option.titre)
                            .font(StyleNuit.police(taille, actif ? .bold : .medium).monospacedDigit())
                            .lineLimit(1)
                        if let nombre = pastilles[option.valeur] {
                            Text("\(nombre)")
                                .font(StyleNuit.police(10, .heavy).monospacedDigit())
                                .foregroundStyle(.white)
                                .frame(minWidth: 16, minHeight: 16)
                                .background(StyleNuit.pastille, in: Capsule())
                                .accessibilityLabel("\(nombre) en attente")
                        }
                    }
                    .foregroundStyle(actif ? StyleNuit.texteSur(accent) : StyleNuit.doux)
                    .frame(maxWidth: .infinity, minHeight: 28)
                    .background(actif ? accent : .clear, in: RoundedRectangle(cornerRadius: StyleNuit.rayonControle - 2))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(actif ? [.isButton, .isSelected] : .isButton)
            }
        }
        .padding(3)
        .background(StyleNuit.fond.opacity(0.9), in: RoundedRectangle(cornerRadius: StyleNuit.rayonControle + 1))
    }
}

/// Une barre qui se remplit, sans chiffres. Pas interactive.
struct JaugeNuit: View {
    let valeur: Double      // 0...1
    var accent: Color

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(StyleNuit.fond.opacity(0.9))
                Capsule().fill(accent)
                    .frame(width: max(6, g.size.width * min(max(valeur, 0), 1)))
            }
        }
        .frame(height: 6)
    }
}

/// Un bouton discret : texte et icône, fond léger, jamais plus grand que son contenu.
struct BoutonNuit: ButtonStyle {
    enum Ton { case normal, accent(Color), danger }
    var ton: Ton = .normal

    func makeBody(configuration: Configuration) -> some View {
        Corps(ton: ton, label: configuration.label, enfonce: configuration.isPressed)
    }

    /// S'éclaire sous la souris ; éteint, il reste lisible sans appeler au clic.
    private struct Corps<Contenu: View>: View {
        let ton: Ton
        let label: Contenu
        let enfonce: Bool
        @Environment(\.isEnabled) private var actif
        @State private var survol = false

        var body: some View {
            let (premierPlan, fond): (Color, Color) = switch ton {
            case _ where !actif: (StyleNuit.doux.opacity(0.75), StyleNuit.relief.opacity(0.45))
            case .normal: (StyleNuit.texte, StyleNuit.relief.opacity(0.8))
            case .accent(let c): (StyleNuit.texteSur(c), c)
            case .danger: (StyleNuit.danger, StyleNuit.danger.opacity(0.13))
            }
            label
                .font(StyleNuit.police(12, .semibold))
                .foregroundStyle(premierPlan)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(fond, in: Capsule())
                .overlay(Capsule().fill(.white.opacity(survol && actif ? 0.1 : 0)).allowsHitTesting(false))
                .opacity(enfonce ? 0.7 : 1)
                .onHover { survol = $0 }
        }
    }
}

/// Une petite étiquette arrondie (jours actifs, date, teinte…).
struct EtiquetteNuit: View {
    let texte: String
    var icone: String?
    var pastille: Color?

    var body: some View {
        HStack(spacing: 6) {
            if let pastille {
                Circle().fill(pastille).frame(width: 8, height: 8)
            } else if let icone {
                Image(systemName: icone).font(.system(size: 10.5, weight: .semibold))
            }
            Text(texte).font(StyleNuit.police(11.5, .semibold))
        }
        .foregroundStyle(StyleNuit.doux)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(StyleNuit.fond.opacity(0.7), in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Fond

/// Le ciel : un dégradé et quelques étoiles très discrètes (calculées une fois).
private struct CielEtoile: View {
    private static let etoiles: [(x: CGFloat, y: CGFloat, r: CGFloat, o: Double)] = [
        (0.07, 0.10, 1.3, 0.32), (0.21, 0.05, 1.0, 0.22), (0.35, 0.15, 1.5, 0.26),
        (0.52, 0.06, 1.1, 0.20), (0.68, 0.12, 1.7, 0.34), (0.81, 0.05, 1.2, 0.24),
        (0.93, 0.14, 1.4, 0.30), (0.96, 0.30, 1.0, 0.18), (0.04, 0.32, 1.0, 0.18),
    ]

    var body: some View {
        GeometryReader { g in
            ZStack {
                LinearGradient(colors: [StyleNuit.ciel, StyleNuit.fond], startPoint: .top, endPoint: .bottom)
                ForEach(Array(Self.etoiles.enumerated()), id: \.offset) { _, e in
                    Circle()
                        .fill(Color.white.opacity(e.o))
                        .frame(width: e.r * 2, height: e.r * 2)
                        .position(x: g.size.width * e.x, y: g.size.height * e.y)
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

extension View {
    /// Fond de nuit, texte clair, mode sombre : à mettre sur le contenu de chaque fenêtre.
    func fondFenetreNuit() -> some View {
        self
            .foregroundStyle(StyleNuit.texte)
            .background(CielEtoile())
            .ignoresSafeArea()   // la barre de titre est transparente : le contenu part du haut de la fenêtre
            .environment(\.colorScheme, .dark)
    }
}
