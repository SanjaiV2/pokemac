// Les deux menus de PokéMac, dans le même style de nuit que la fiche et les réglages :
// la fenêtre de la patte dans la barre de menu (MenuBarExtra en style « fenêtre ») et le panneau
// qui s'ouvre au clic droit sur la créature. Les deux montrent la même liste d'actions ;
// ils ne font qu'appeler les actions branchées dans `App/`.

import AppKit
import SwiftUI

/// Ce que les menus savent faire (branché dans `App/`).
struct ActionsMenu {
    var basculerCreature: () -> Void = {}
    var cacherUneHeure: () -> Void = {}
    var ecrireUnMot: () -> Void = {}
    /// Les mots qui attendent d'être lus, et les demandes d'amis : leur ligne n'existe que s'il y en a.
    var courrier: (nombre: () -> Int, lire: () -> Void) = ({ 0 }, {})
    var demandes: (nombre: () -> Int, ouvrir: () -> Void) = ({ 0 }, {})
    var ouvrirAmis: () -> Void = {}
    /// V3 : une visite est en cours (la ligne « Rentrer à la maison » n'existe que pendant).
    var visite: (enCours: () -> Bool, rentrer: () -> Void) = ({ false }, {})
    var ouvrirFiche: () -> Void = {}
    var ouvrirReglages: () -> Void = {}
    var quitter: () -> Void = {}
    /// Outils de test (build de debug seulement).
    var outilsDeTest: [(titre: String, coche: () -> Bool, action: () -> Void)] = []
    /// Le profil montré en haut du menu (nom, espèce, stade) ; nil = pas de créature encore.
    var modeleFiche: ModeleFiche?
}

// MARK: - Le contenu commun

/// Le contenu des deux menus : la créature en haut, puis une ligne par action.
struct PanneauMenu: View {
    let actions: ActionsMenu
    /// Vrai pour la fenêtre de la patte : elle propose « afficher / cacher » (au clic droit, la créature est visible)
    /// mais ni « Cacher 1 heure » ni les outils de test, qui restent au clic droit.
    var avecBascule = false
    /// Ferme le menu une fois l'action lancée.
    var fermer: () -> Void = {}

    static let largeur: CGFloat = 272

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            entete
            FiletNuit().padding(.vertical, 8)
            VStack(spacing: 2) {
                let (mots, demandes) = (actions.courrier.nombre(), actions.demandes.nombre())
                if mots > 0 { ligne("envelope.badge", mots == 1 ? "Lire ton mot" : "Lire tes \(mots) mots", actions.courrier.lire, attend: true) }
                if demandes > 0 {
                    ligne("person.badge.plus", demandes == 1 ? "Voir ta demande d'ami" : "Voir tes \(demandes) demandes d'amis",
                          actions.demandes.ouvrir, attend: true)
                }
                if actions.visite.enCours() { ligne("house", "Rentrer à la maison", actions.visite.rentrer, attend: true) }
                ligne("envelope", "Écrire un mot", actions.ecrireUnMot)
                ligne("person.2", "Amis", actions.ouvrirAmis)
                if avecBascule { ligne("eye", "Afficher / cacher la créature", actions.basculerCreature) }
                if !avecBascule { ligne("moon.zzz", "Cacher 1 heure", actions.cacherUneHeure) }
                ligne("person.text.rectangle", "Ouvrir la fiche", actions.ouvrirFiche)
                ligne("gearshape", "Réglages…", actions.ouvrirReglages)
            }
            // Les outils de test ne sont que dans le menu du clic droit : la fenêtre de la patte reste nette.
            if !avecBascule, !actions.outilsDeTest.isEmpty {
                FiletNuit().padding(.vertical, 8)
                VStack(spacing: 2) {
                    ForEach(Array(actions.outilsDeTest.enumerated()), id: \.offset) { _, outil in
                        ligne("wrench.and.screwdriver", outil.titre, outil.action, coche: outil.coche())
                    }
                }
            }
            FiletNuit().padding(.vertical, 8)
            ligne("power", "Quitter PokéMac", actions.quitter, ton: .danger)
        }
        .padding(10)
        .frame(width: Self.largeur)
        .fondFenetreNuit()
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(StyleNuit.filet, lineWidth: 1))
    }

    // MARK: En-tête adapté à l'espèce (avatar animé, humeur, ambiance)

    private var entete: some View {
        let contenu = actions.modeleFiche?.contenu
        let accent = contenu.map { StyleNuit.couleur($0.teinte) } ?? StyleNuit.accent
        let ambiance = contenu.map { Self.ambiance(pour: $0.espece) }
            ?? (icone: "pawprint.fill", texte: "Prête à naître")

        return ZStack(alignment: .topTrailing) {
            // Lueur d'ambiance de la couleur de la créature
            RadialGradient(
                colors: [accent.opacity(0.24), .clear],
                center: .topLeading,
                startRadius: 4,
                endRadius: 170
            )
            .clipShape(RoundedRectangle(cornerRadius: 14))

            HStack(spacing: 12) {
                Group {
                    if let contenu {
                        PortraitCreature(espece: contenu.espece, couleur: accent, taille: 58, anime: true,
                                         objets: contenu.objetsPortes, adulte: contenu.adulte)
                    } else {
                        Image(systemName: "pawprint.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(StyleNuit.doux)
                    }
                }
                .frame(width: 58, height: 58)
                .background(accent.opacity(0.16), in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(accent.opacity(0.45), lineWidth: 1))

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(contenu?.nom ?? "PokéMac")
                            .font(StyleNuit.police(16, .heavy))
                            .lineLimit(1)
                        if contenu?.brillante == true {
                            Text("✨")
                                .font(.system(size: 12))
                        }
                    }
                    Text(contenu.map { "\($0.espece.nom) · \($0.stade)" } ?? "Pas encore de créature")
                        .font(StyleNuit.police(11.5, .semibold))
                        .foregroundStyle(accent)
                        .lineLimit(1)
                    Label(ambiance.texte, systemImage: ambiance.icone)
                        .font(StyleNuit.police(10.5, .medium))
                        .foregroundStyle(StyleNuit.doux)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(8)
        }
        .background(StyleNuit.panneau.opacity(0.72), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(accent.opacity(0.28), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    private static func ambiance(pour espece: Espece) -> (icone: String, texte: String) {
        switch espece {
        case .codeur: ("terminal.fill", "En plein code")
        case .gamer: ("gamecontroller.fill", "Prêt pour la partie")
        case .lecteur: ("book.fill", "Dans son bouquin")
        case .reveur: ("cloud.moon.fill", "La tête dans les nuages")
        case .bavard: ("flame.fill", "Prêt à papoter")
        case .toucheATout: ("sparkles", "Curieux de tout")
        }
    }

    private func ligne(_ icone: String, _ titre: String, _ action: @escaping () -> Void,
                       ton: LigneMenu.Ton = .normal, coche: Bool? = nil, attend: Bool = false) -> some View {
        let accent = actions.modeleFiche?.contenu.map { StyleNuit.couleur($0.teinte) } ?? StyleNuit.accent
        return LigneMenu(icone: icone, titre: titre, accent: accent, ton: ton, coche: coche, attend: attend) {
            fermer()
            action()
        }
    }
}

/// Une ligne de menu : une pastille d'icône qui s'illumine au survol, le titre, un fond léger.
private struct LigneMenu: View {
    enum Ton { case normal, danger }
    let icone: String
    let titre: String
    var accent: Color = StyleNuit.accent
    var ton: Ton = .normal
    var coche: Bool?
    /// Quelque chose attend : l'icône est allumée sans même passer dessus.
    var attend = false
    let action: () -> Void
    @State private var survol = false

    var body: some View {
        let couleur = ton == .danger ? StyleNuit.danger : StyleNuit.texte
        let couleurIcone = ton == .danger ? StyleNuit.danger : survol || attend ? StyleNuit.texteSur(accent) : StyleNuit.doux
        let fondIcone = ton == .danger
            ? StyleNuit.danger.opacity(survol ? 0.25 : 0.12)
            : (survol || attend ? accent : StyleNuit.fond.opacity(0.8))

        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icone)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(couleurIcone)
                    .frame(width: 26, height: 26)
                    .background(fondIcone, in: RoundedRectangle(cornerRadius: 8))
                    .scaleEffect(survol ? 1.08 : 1)
                Text(titre).font(StyleNuit.police(13, attend ? .bold : .medium)).foregroundStyle(couleur)
                Spacer(minLength: 6)
                if coche == true {
                    Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)).foregroundStyle(accent)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(survol ? StyleNuit.relief.opacity(0.75) : .clear, in: RoundedRectangle(cornerRadius: 10))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { dedans in
            withAnimation(.spring(response: 0.2, dampingFraction: 0.78)) {
                survol = dedans
            }
        }
        .accessibilityAddTraits(coche == true ? [.isButton, .isSelected] : .isButton)
    }
}

// MARK: - La patte dans la barre de menu

/// La fenêtre qui s'ouvre sous la patte (`MenuBarExtra` en style `.window`).
struct MenuBarre: View {
    let actions: ActionsMenu

    var body: some View {
        PanneauMenu(actions: actions, avecBascule: true, fermer: Self.fermerLaFenetre)
    }

    /// Ferme la fenêtre de la patte (sans toucher à l'icône elle-même). Sans effet si elle est déjà fermée.
    static func fermerLaFenetre() {
        for fenetre in NSApp.windows where String(describing: type(of: fenetre)).contains("MenuBarExtra") {
            fenetre.orderOut(nil)
        }
    }
}

// MARK: - Le clic droit sur la créature

/// Une fenêtre sans bordure qui prend le focus sans activer l'app, comme un menu.
private final class FenetreMenu: NSPanel {
    override var canBecomeKey: Bool { true }
}

/// Le panneau du clic droit : s'ouvre au point cliqué, se ferme au premier clic ailleurs, avec Échap
/// ou dès qu'une action est lancée.
final class MenuCreature: NSObject {
    var actions = ActionsMenu()
    private var fenetre: FenetreMenu?
    private var moniteurs: [Any] = []

    /// `x`, `y` : le point du clic, en coordonnées globales (origine en bas à gauche).
    func afficher(x: Double, y: Double) {
        fermer()
        let vue = NSHostingView(rootView: PanneauMenu(actions: actions, fermer: { [weak self] in self?.fermer() }))
        vue.layoutSubtreeIfNeeded()
        let taille = vue.fittingSize

        let fenetre = FenetreMenu(contentRect: CGRect(origin: .zero, size: taille),
                                  styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        fenetre.contentView = vue
        fenetre.isOpaque = false
        fenetre.backgroundColor = .clear
        fenetre.hasShadow = true
        fenetre.level = .popUpMenu
        fenetre.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        fenetre.isReleasedWhenClosed = false
        fenetre.setFrameOrigin(Self.origine(taille: taille, clicX: x, clicY: y))
        fenetre.makeKeyAndOrderFront(nil)
        self.fenetre = fenetre
        surveiller()
    }

    func fermer() {
        moniteurs.forEach { NSEvent.removeMonitor($0) }
        moniteurs = []
        fenetre?.orderOut(nil)
        fenetre = nil
    }

    var estOuvert: Bool { fenetre?.isVisible ?? false }

    /// Le coin haut gauche du panneau au point du clic, décalé pour rester entier dans l'écran.
    static func origine(taille: CGSize, clicX: Double, clicY: Double) -> CGPoint {
        let clic = CGPoint(x: clicX, y: clicY)
        let ecran = NSScreen.screens.first { $0.frame.contains(clic) } ?? NSScreen.main
        var origine = CGPoint(x: clic.x, y: clic.y - taille.height)
        guard let zone = ecran?.visibleFrame else { return origine }
        origine.x = min(max(origine.x, zone.minX + 6), zone.maxX - taille.width - 6)
        origine.y = min(max(origine.y, zone.minY + 6), zone.maxY - taille.height - 6)
        return origine
    }

    private func surveiller() {
        let clics: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        if let global = NSEvent.addGlobalMonitorForEvents(matching: clics, handler: { [weak self] _ in self?.fermer() }) {
            moniteurs.append(global)
        }
        if let local = NSEvent.addLocalMonitorForEvents(matching: clics.union(.keyDown), handler: { [weak self] evenement in
            guard let self, let fenetre = self.fenetre else { return evenement }
            if evenement.type == .keyDown {
                if evenement.keyCode == 53 { self.fermer(); return nil }   // Échap
                return evenement
            }
            if evenement.window !== fenetre { self.fermer() }
            return evenement
        }) {
            moniteurs.append(local)
        }
    }
}
