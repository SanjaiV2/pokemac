// La fenêtre de réglages : une seule à la fois, ramenée au premier plan si elle est déjà ouverte.

import AppKit
import SwiftUI

final class FenetreReglages {
    let modele: ModeleReglages
    private var fenetre: NSWindow?

    init(modele: ModeleReglages) {
        self.modele = modele
    }

    func ouvrir() {
        modele.relireLancement()
        let fenetre = self.fenetre ?? creerFenetre()
        self.fenetre = fenetre
        if !fenetre.isVisible { fenetre.center() }
        // Sans icône dans le Dock (LSUIElement), l'app n'est pas active : sans ça, la fenêtre
        // s'ouvrirait derrière les autres apps.
        NSApp.activate()
        fenetre.makeKeyAndOrderFront(nil)
    }

    var estOuverte: Bool { fenetre?.isVisible ?? false }

    private func creerFenetre() -> NSWindow {
        let fenetre = NSWindow(
            contentRect: CGRect(x: 0, y: 0, width: ReglagesPreferences.largeurFenetre, height: ReglagesPreferences.hauteurFenetre),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        fenetre.title = "Réglages de PokéMac"
        fenetre.isReleasedWhenClosed = false
        fenetre.minSize = CGSize(width: 400, height: 420)
        fenetre.contentView = NSHostingView(rootView: VueReglages(modele: modele))
        return fenetre
    }
}
