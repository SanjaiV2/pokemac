// Copier-coller → `microReaction(.copierColler)`.
// On regarde seulement le COMPTEUR de changements du presse-papiers : il augmente à
// chaque copie. On ne lit JAMAIS ce qui a été copié (règle d'or 4).
// macOS ne prévient pas des copies : petit relevé toutes les secondes (quasi gratuit).

import AppKit

final class CapteurPressePapiers: Capteur {
    private let emettre: Emetteur
    private var minuteur: Timer?
    private var dernierCompteur = NSPasteboard.general.changeCount

    init(emettre: @escaping Emetteur) {
        self.emettre = emettre
    }

    func demarrer() {
        dernierCompteur = NSPasteboard.general.changeCount
        let t = Timer.scheduledTimer(withTimeInterval: ReglagesCapteurs.relevePressePapiers, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.relever() }
        }
        t.tolerance = 0.3
        minuteur = t
    }

    func arreter() {
        minuteur?.invalidate()
        minuteur = nil
    }

    private func relever() {
        let compteur = NSPasteboard.general.changeCount
        guard compteur != dernierCompteur else { return }
        dernierCompteur = compteur
        // Une copie faite depuis notre propre app (la créature) ne compte pas.
        guard NSWorkspace.shared.frontmostApplication?.bundleIdentifier != Bundle.main.bundleIdentifier else { return }
        emettre(.microReaction(.copierColler))
    }
}
