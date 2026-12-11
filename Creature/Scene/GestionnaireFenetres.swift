import AppKit
import SpriteKit

/// Crée une fenêtre transparente par écran, et les recrée quand un écran
/// est branché, débranché ou change de résolution.
@MainActor
final class GestionnaireFenetres {
    private var fenetres: [FenetreScene] = []
    private var observateur: NSObjectProtocol?

    func demarrer() {
        construire()
        observateur = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.construire() }
        }
    }

    private func construire() {
        fenetres.forEach { $0.orderOut(nil) }
        fenetres = NSScreen.screens.enumerated().map { index, ecran in
            // L'écran 0 est celui de la barre de menu : la créature y démarre.
            creerFenetre(ecran: ecran, avecCreature: index == 0)
        }
    }

    private func creerFenetre(ecran: NSScreen, avecCreature: Bool) -> FenetreScene {
        let fenetre = FenetreScene(ecran: ecran)
        let vue = SKView(frame: CGRect(origin: .zero, size: ecran.frame.size))
        vue.allowsTransparency = true
        vue.preferredFramesPerSecond = Reglages.imagesParSeconde

        let scene = SceneCreature(size: ecran.frame.size)
        if avecCreature {
            // Haut du Dock (ou bas de l'écran si le Dock est caché ou sur le côté).
            scene.afficherCreature(hauteurSol: ecran.visibleFrame.minY - ecran.frame.minY)
        }
        vue.presentScene(scene)
        // Écran sans créature : rien à dessiner, on met en pause (0 % de CPU).
        vue.isPaused = !avecCreature

        fenetre.contentView = vue
        fenetre.orderFrontRegardless()
        return fenetre
    }
}
