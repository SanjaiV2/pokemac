import AppKit
import SpriteKit

/// Crée une fenêtre transparente par écran, et les recrée quand un écran
/// est branché, débranché ou change de résolution.
@MainActor
final class GestionnaireFenetres {
    private(set) var fenetres: [FenetreScene] = []
    private(set) var scenes: [SceneCreature] = []
    /// Appelé après chaque reconstruction (nouvel écran, résolution changée).
    var surReconstruction: (() -> Void)?
    private var observateur: NSObjectProtocol?

    func demarrer() {
        construire()
        observateur = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.construire()
                self?.surReconstruction?()
            }
        }
    }

    func vue(ecran index: Int) -> SKView? {
        fenetres.indices.contains(index) ? fenetres[index].contentView as? SKView : nil
    }

    /// Seul l'écran où se trouve la créature dessine ; les autres sont en pause (0 % de CPU).
    func activer(ecran index: Int?) {
        for (i, fenetre) in fenetres.enumerated() {
            (fenetre.contentView as? SKView)?.isPaused = (i != index)
        }
    }

    func changerImagesParSeconde(_ images: Int) {
        fenetres.forEach { ($0.contentView as? SKView)?.preferredFramesPerSecond = images }
    }

    private func construire() {
        fenetres.forEach { $0.orderOut(nil) }
        fenetres = NSScreen.screens.map(creerFenetre)
        scenes = fenetres.compactMap { ($0.contentView as? SKView)?.scene as? SceneCreature }
    }

    private func creerFenetre(ecran: NSScreen) -> FenetreScene {
        let fenetre = FenetreScene(ecran: ecran)
        let vue = SKView(frame: CGRect(origin: .zero, size: ecran.frame.size))
        vue.allowsTransparency = true
        vue.preferredFramesPerSecond = Reglages.imagesParSeconde
        vue.presentScene(SceneCreature(cadreEcran: ecran.frame))
        vue.isPaused = true
        fenetre.contentView = vue
        fenetre.orderFrontRegardless()
        return fenetre
    }
}
