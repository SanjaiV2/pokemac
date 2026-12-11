import SpriteKit

/// Ce qu'on voit de la créature. Forme provisoire (un carré) en attendant les dessins.
/// Le nœud est ancré au milieu du bas : sa position = les pieds.
final class Apparence: SKNode {
    private let taille = Reglages.tailleCreature
    /// Le corps est dans son propre nœud pour l'écraser sans bouger le reste.
    let corps = SKNode()
    private let forme: SKSpriteNode
    private let brasGauche: SKSpriteNode
    private let brasDroit: SKSpriteNode
    private var etoiles: SKNode?

    override init() {
        forme = SKSpriteNode(color: .systemOrange, size: CGSize(width: taille, height: taille))
        forme.anchorPoint = CGPoint(x: 0.5, y: 0)
        brasGauche = SKSpriteNode(color: .systemOrange, size: CGSize(width: taille * 0.3, height: 4))
        brasDroit = SKSpriteNode(color: .systemOrange, size: CGSize(width: taille * 0.3, height: 4))
        super.init()
        addChild(corps)
        corps.addChild(forme)
        for (bras, cote) in [(brasGauche, -1.0), (brasDroit, 1.0)] {
            bras.position = CGPoint(x: cote * taille * 0.6, y: taille * 0.6)
            bras.isHidden = true
            corps.addChild(bras)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) n'est pas utilisé")
    }

    /// Petit écrasement à l'atterrissage (plus fort si la chute est haute).
    func ecraser(force: CGFloat = 1) {
        corps.removeAction(forKey: "ecrasement")
        let f = min(max(force, 0.3), 1)
        let ecrase = SKAction.group([
            .scaleX(to: 1 + 0.3 * f, duration: 0.06),
            .scaleY(to: 1 - 0.3 * f, duration: 0.06),
        ])
        let retour = SKAction.group([.scaleX(to: 1, duration: 0.18), .scaleY(to: 1, duration: 0.18)])
        retour.timingMode = .easeOut
        corps.run(.sequence([ecrase, retour]), withKey: "ecrasement")
    }

    func montrerBras(_ visibles: Bool) {
        brasGauche.isHidden = !visibles
        brasDroit.isHidden = !visibles
    }

    func montrerEtoiles(_ visibles: Bool) {
        etoiles?.removeFromParent()
        etoiles = nil
        guard visibles else { return }
        let ronde = SKNode()
        ronde.position = CGPoint(x: 0, y: taille + 8)
        for i in 0..<3 {
            let etoile = SKLabelNode(text: "★")
            etoile.fontSize = 12
            etoile.fontColor = .systemYellow
            let angle = CGFloat(i) * 2 * .pi / 3
            etoile.position = CGPoint(x: cos(angle) * 16, y: sin(angle) * 5)
            ronde.addChild(etoile)
        }
        ronde.run(.repeatForever(.customAction(withDuration: 1) { noeud, temps in
            for (i, enfant) in noeud.children.enumerated() {
                let angle = CGFloat(i) * 2 * .pi / 3 + temps * 2 * .pi
                enfant.position = CGPoint(x: cos(angle) * 16, y: sin(angle) * 5)
            }
        }))
        addChild(ronde)
        etoiles = ronde
    }

    /// Petit nuage de fumée à un endroit de la scène (téléportation).
    static func fumee(dans scene: SKScene, a point: CGPoint) {
        for i in 0..<6 {
            let bouffee = SKShapeNode(circleOfRadius: 8)
            bouffee.fillColor = NSColor(white: 0.9, alpha: 0.9)
            bouffee.strokeColor = .clear
            bouffee.position = CGPoint(x: point.x, y: point.y + 20)
            scene.addChild(bouffee)
            let angle = CGFloat(i) * .pi / 3
            bouffee.run(.sequence([
                .group([
                    .moveBy(x: cos(angle) * 28, y: sin(angle) * 28, duration: 0.45),
                    .scale(to: 2, duration: 0.45),
                    .fadeOut(withDuration: 0.45),
                ]),
                .removeFromParent(),
            ]))
        }
    }
}
