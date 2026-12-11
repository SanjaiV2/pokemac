import AppKit

/// PROVISOIRE (simulation de la partie de B) : répond aux demandes de la créature tant que
/// la fiche et le menu de B ne sont pas prêts. À débrancher dans `App/` quand B les fournit.
@MainActor
final class MenuProvisoire: NSObject {
    private weak var creature: ControleurCreature?
    /// Efface le profil gardé par la mémoire de B (branché dans `App/`).
    var surEffacerProfil: (() -> Void)?
    private lazy var panneau = PanneauDebug { [weak self] evenement in self?.creature?.recevoir(evenement) }

    init(creature: ControleurCreature) {
        self.creature = creature
    }

    func repondre(_ demande: DemandeCreature) {
        switch demande {
        case .ouvrirFiche:
            creature?.direBulle("📇")
        case let .ouvrirMenu(x, y):
            menu().popUp(positioning: nil, at: NSPoint(x: x, y: y), in: nil)
        }
    }

    private func menu() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Cacher 1 heure", action: #selector(cacherUneHeure), keyEquivalent: ""))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Panneau de test…", action: #selector(ouvrirPanneau), keyEquivalent: ""))
        let plateformes = NSMenuItem(title: "Afficher les plateformes", action: #selector(basculerPlateformes), keyEquivalent: "")
        plateformes.state = (creature?.afficherPlateformes ?? false) ? .on : .off
        menu.addItem(plateformes)
        menu.addItem(NSMenuItem(title: "Effacer le profil (accueil au prochain lancement)", action: #selector(effacerProfil), keyEquivalent: ""))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quitter PokéMac", action: #selector(quitter), keyEquivalent: ""))
        menu.items.forEach { $0.target = self }
        return menu
    }

    @objc private func cacherUneHeure() {
        creature?.cacherPendant(3600)
    }

    @objc private func ouvrirPanneau() {
        panneau.ouvrir()
    }

    @objc private func basculerPlateformes() {
        creature?.afficherPlateformes.toggle()
    }

    @objc private func effacerProfil() {
        surEffacerProfil?()
    }

    @objc private func quitter() {
        NSApp.terminate(nil)
    }
}
