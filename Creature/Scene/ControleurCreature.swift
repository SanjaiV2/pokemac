import AppKit
import SpriteKit

/// Chef d'orchestre de la créature : relie la carte du monde, les fenêtres de scène,
/// la physique, le comportement et l'apparence. C'est le seul objet que `App/` connaît côté A.
@MainActor
final class ControleurCreature {
    private let fenetres = GestionnaireFenetres()
    private let monde = ObservateurMonde()
    private let apparence = Apparence()
    private var physique = MoteurPhysique(position: .zero)
    private var comportement = Comportement()
    private var derniereImage: TimeInterval?
    private var embarqueeJusqua: TimeInterval = 0
    private var ecranActuel: Int?
    var afficherPlateformes = false {
        didSet { dessinerPlateformes() }
    }

    func demarrer() {
        Son.precharger()
        fenetres.surReconstruction = { [weak self] in self?.reconstruire() }
        fenetres.demarrer()
        monde.surMiseAJour = { [weak self] _ in self?.dessinerPlateformes() }
        monde.demarrer()
        apparaitre()
        reconstruire()
    }

    /// Elle arrive par le haut de l'écran principal et tombe sur ce qu'elle trouve.
    private func apparaitre() {
        guard let ecran = monde.carte.ecrans.first else { return }
        physique = MoteurPhysique(position: CGPoint(x: ecran.cadre.midX, y: ecran.basBarreMenu))
        physique.tomber()
    }

    private func reconstruire() {
        monde.lire(forcer: true)
        ecranActuel = nil
        for scene in fenetres.scenes {
            scene.surImage = { [weak self] temps in self?.image(temps) }
        }
        placerSurEcran()
        dessinerPlateformes()
    }

    // MARK: - Une image

    private func image(_ temps: TimeInterval) {
        let dt = min(temps - (derniereImage ?? temps), 1.0 / 20)
        derniereImage = temps
        guard dt > 0 else { return }

        // Pendant qu'une fenêtre l'embarque, on relit les fenêtres à chaque image pour suivre sans à-coups.
        if temps < embarqueeJusqua { monde.lire() }

        let carte = monde.carte
        let evenements = physique.avancer(dt: dt, carte: carte)
        let signaux = comportement.decider(dt: dt, physique: &physique, carte: carte, evenements: evenements)
        for signal in signaux { jouer(signal, temps: temps) }
        if evenements.contains(.embarquee) { embarqueeJusqua = temps + 0.5 }
        apparence.montrerBras(temps < embarqueeJusqua && physique.estAuSol)

        placerSurEcran()
    }

    private func jouer(_ signal: SignalCorps, temps: TimeInterval) {
        switch signal {
        case .saute, .grimpe:
            break
        case .cri:
            Son.cri.jouer()
        case .atterrissage(let hauteur):
            if hauteur > 20 { apparence.ecraser(force: hauteur / Reglages.hauteurEtourdie) }
        case .etourdie:
            apparence.ecraser(force: 1)
            apparence.montrerEtoiles(true)
            Son.rebond.jouer()
        case .finEtourdie:
            apparence.montrerEtoiles(false)
        case .embarquee:
            break
        case .teleportee(let depart):
            if let scene = scene(contenant: depart) { Apparence.fumee(dans: scene, a: scene.versLocal(depart)) }
            placerSurEcran()
            if let scene = apparence.scene { Apparence.fumee(dans: scene, a: apparence.position) }
            Son.fumee.jouer()
        }
    }

    // MARK: - Affichage

    /// Met la créature dans la scène de l'écran où elle se trouve (un seul écran à la fois).
    private func placerSurEcran() {
        let carte = monde.carte
        let point = CGPoint(x: physique.position.x, y: physique.position.y + 1)
        guard let ecran = carte.ecran(contenant: point) ?? carte.ecranLePlusProche(de: point),
              fenetres.scenes.indices.contains(ecran.index) else { return }
        let scene = fenetres.scenes[ecran.index]
        if ecranActuel != ecran.index || apparence.scene !== scene {
            apparence.removeFromParent()
            scene.addChild(apparence)
            ecranActuel = ecran.index
            derniereImage = nil
            fenetres.activer(ecran: ecran.index)
        }
        apparence.position = scene.versLocal(physique.position)
    }

    private func scene(contenant point: CGPoint) -> SceneCreature? {
        guard let ecran = monde.carte.ecranLePlusProche(de: point), fenetres.scenes.indices.contains(ecran.index) else { return nil }
        return fenetres.scenes[ecran.index]
    }

    private func dessinerPlateformes() {
        let carte = monde.carte
        for (i, scene) in fenetres.scenes.enumerated() {
            if afficherPlateformes {
                scene.dessinerPlateformes(carte.plateformes.filter {
                    carte.ecranLePlusProche(de: CGPoint(x: $0.xMin + 1, y: $0.y))?.index == i
                })
            } else {
                scene.effacerPlateformes()
            }
        }
    }
}
