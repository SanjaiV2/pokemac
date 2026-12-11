// Les deux menus de PokéMac : l'icône de la barre de menu (SwiftUI, MenuBarExtra) et le clic
// droit sur la créature (NSMenu). Ils ne font qu'appeler les actions branchées dans `App/`.

import AppKit
import SwiftUI

/// Ce que les menus savent faire (branché dans `App/`).
struct ActionsMenu {
    var basculerCreature: () -> Void = {}
    var cacherUneHeure: () -> Void = {}
    var ouvrirFiche: () -> Void = {}
    var ouvrirReglages: () -> Void = {}
    var quitter: () -> Void = {}
    /// Outils de test (build de debug seulement).
    var outilsDeTest: [(titre: String, coche: () -> Bool, action: () -> Void)] = []
}

/// Le menu de l'icône dans la barre de menu.
struct MenuBarre: View {
    let actions: ActionsMenu

    var body: some View {
        Button("Afficher / cacher la créature") { actions.basculerCreature() }
        Button("Ouvrir la fiche") { actions.ouvrirFiche() }
        Button("Réglages…") { actions.ouvrirReglages() }
        Divider()
        Button("Quitter PokéMac") { actions.quitter() }
    }
}

/// Le menu du clic droit sur la créature.
final class MenuCreature: NSObject {
    var actions = ActionsMenu()

    func afficher(x: Double, y: Double) {
        construire().popUp(positioning: nil, at: NSPoint(x: x, y: y), in: nil)
    }

    func construire() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(element("Ouvrir la fiche", #selector(ouvrirFiche)))
        menu.addItem(element("Cacher 1 heure", #selector(cacherUneHeure)))
        menu.addItem(element("Réglages…", #selector(ouvrirReglages)))
        if !actions.outilsDeTest.isEmpty {
            menu.addItem(.separator())
            for (rang, outil) in actions.outilsDeTest.enumerated() {
                let e = element(outil.titre, #selector(outilDeTest(_:)))
                e.tag = rang
                e.state = outil.coche() ? .on : .off
                menu.addItem(e)
            }
        }
        menu.addItem(.separator())
        menu.addItem(element("Quitter PokéMac", #selector(quitter)))
        return menu
    }

    private func element(_ titre: String, _ action: Selector) -> NSMenuItem {
        let e = NSMenuItem(title: titre, action: action, keyEquivalent: "")
        e.target = self
        return e
    }

    @objc private func ouvrirFiche() { actions.ouvrirFiche() }
    @objc private func cacherUneHeure() { actions.cacherUneHeure() }
    @objc private func ouvrirReglages() { actions.ouvrirReglages() }
    @objc private func quitter() { actions.quitter() }
    @objc private func outilDeTest(_ e: NSMenuItem) { actions.outilsDeTest[e.tag].action() }
}
