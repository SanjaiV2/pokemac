// La fenêtre de réglages : large panneau de contrôle sans défilement, cohérent avec l'accueil.

import AppKit
import SwiftUI

final class FenetreReglages {
    let modele: ModeleReglages
    let modeleFiche: ModeleFiche?
    private var fenetre: NSWindow?

    init(modele: ModeleReglages, modeleFiche: ModeleFiche? = nil) {
        self.modele = modele
        self.modeleFiche = modeleFiche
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
            contentRect: CGRect(origin: .zero, size: VueReglages.taille),
            styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        fenetre.title = "Réglages de PokéMac"
        fenetre.isReleasedWhenClosed = false
        StyleNuit.configurerFenetre(fenetre, taille: VueReglages.taille)
        fenetre.contentView = StyleNuit.contenu(VueReglages(modele: modele, modeleFiche: modeleFiche))
        return fenetre
    }
}
