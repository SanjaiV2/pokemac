import SpriteKit

/// Scène SpriteKit d'un écran. Fond transparent ; la créature n'est ajoutée
/// que sur l'écran où elle se trouve (un seul écran à la fois).
final class SceneCreature: SKScene {
    private(set) var creature: SKSpriteNode?

    override init(size: CGSize) {
        super.init(size: size)
        backgroundColor = .clear
        scaleMode = .resizeFill
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) n'est pas utilisé")
    }

    /// Forme provisoire : un carré, posé au-dessus du Dock (en attendant la carte du monde, A2).
    func afficherCreature(hauteurSol: CGFloat) {
        let taille = Reglages.tailleCreature
        let carre = SKSpriteNode(color: .systemOrange, size: CGSize(width: taille, height: taille))
        carre.name = "creature"
        carre.position = CGPoint(x: size.width / 2, y: hauteurSol + taille / 2)
        addChild(carre)
        creature = carre
    }
}
