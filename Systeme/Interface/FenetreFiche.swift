// La fiche de la créature : une fenêtre ouverte au double-clic (`DemandeCreature.ouvrirFiche`).
// Une seule fenêtre : un nouveau double-clic la ramène au premier plan au lieu d'en ouvrir une autre.

import AppKit
import SwiftUI

final class FenetreFiche {
    let modele: ModeleFiche
    private var fenetre: NSWindow?

    init(memoire: Memoire?, social: ServiceSocial) {
        modele = ModeleFiche(memoire: memoire)
        modele.social = social
    }

    /// Ouvre la fiche au-dessus du point (x, y) en coordonnées globales (le haut de la créature),
    /// ou ramène celle qui est déjà ouverte.
    func ouvrir(x: Double, y: Double) {
        modele.relire()
        let fenetre = self.fenetre ?? creerFenetre()
        self.fenetre = fenetre
        if !fenetre.isVisible { placer(fenetre, x: x, y: y) }
        if let nom = modele.contenu?.nom { fenetre.title = "Fiche de \(nom)" }
        // Sans icône dans le Dock (LSUIElement), l'app n'est pas active : sans ça, la fenêtre
        // s'ouvrirait derrière les autres apps.
        NSApp.activate()
        fenetre.makeKeyAndOrderFront(nil)
    }

    var estOuverte: Bool { fenetre?.isVisible ?? false }

    private func creerFenetre() -> NSWindow {
        let fenetre = NSWindow(
            contentRect: CGRect(origin: .zero, size: VueFiche.taille),
            styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        fenetre.title = "Fiche"
        fenetre.isReleasedWhenClosed = false
        StyleNuit.configurerFenetre(fenetre, taille: VueFiche.taille)
        fenetre.contentView = StyleNuit.contenu(VueFiche(modele: modele))
        return fenetre
    }

    /// Juste au-dessus de la créature, sans dépasser de l'écran où elle se trouve.
    private func placer(_ fenetre: NSWindow, x: Double, y: Double) {
        let point = CGPoint(x: x, y: y)
        let ecran = NSScreen.screens.first { $0.frame.contains(point) } ?? NSScreen.main
        guard let zone = ecran?.visibleFrame else { fenetre.center(); return }
        let taille = fenetre.frame.size
        var origine = CGPoint(x: point.x - taille.width / 2, y: point.y + ReglagesFiche.ecartCreature)
        origine.x = min(max(origine.x, zone.minX), zone.maxX - taille.width)
        origine.y = min(max(origine.y, zone.minY), zone.maxY - taille.height)
        fenetre.setFrameOrigin(origine)
    }
}
