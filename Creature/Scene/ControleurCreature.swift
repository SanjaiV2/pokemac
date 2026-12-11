import AppKit
import SpriteKit

/// Chef d'orchestre de la créature : relie la carte du monde, les fenêtres de scène
/// et le corps. C'est le seul objet que `App/` connaît côté A.
@MainActor
final class ControleurCreature {
    private let fenetres = GestionnaireFenetres()
    private let monde = ObservateurMonde()
    private let creature = SKSpriteNode(
        color: .systemOrange,
        size: CGSize(width: Reglages.tailleCreature, height: Reglages.tailleCreature)
    )
    /// Position de la créature (milieu du bas), en coordonnées globales.
    private var position = CGPoint.zero
    var afficherPlateformes = true

    func demarrer() {
        creature.anchorPoint = CGPoint(x: 0.5, y: 0)
        fenetres.surReconstruction = { [weak self] in self?.monde.lire(forcer: true) }
        fenetres.demarrer()
        monde.surMiseAJour = { [weak self] carte in self?.carteMiseAJour(carte) }
        monde.demarrer()
    }

    /// Provisoire (A2) : la créature se pose sur la plus haute plateforme au milieu de l'écran principal.
    private func carteMiseAJour(_ carte: CarteMonde) {
        guard let ecran = carte.ecrans.first else { return }
        let x = ecran.cadre.midX
        if let plateforme = carte.plateformeSous(x: x, y: ecran.cadre.maxY) {
            position = CGPoint(x: x, y: plateforme.y)
        }
        afficher(sur: ecran.index, carte: carte)
    }

    private func afficher(sur index: Int, carte: CarteMonde) {
        guard fenetres.scenes.indices.contains(index) else { return }
        let scene = fenetres.scenes[index]
        if creature.scene !== scene {
            creature.removeFromParent()
            scene.addChild(creature)
            fenetres.activer(ecran: index)
        }
        creature.position = scene.versLocal(position)
        for (i, s) in fenetres.scenes.enumerated() {
            if afficherPlateformes {
                s.dessinerPlateformes(carte.plateformes.filter { carte.ecran(contenant: CGPoint(x: $0.xMin, y: $0.y))?.index == i })
            } else {
                s.effacerPlateformes()
            }
        }
    }
}
