import SpriteKit

/// Scène SpriteKit d'un écran, à fond transparent. Elle convertit les coordonnées
/// globales (celles de la carte du monde) en coordonnées de l'écran.
final class SceneCreature: SKScene {
    let origineEcran: CGPoint
    /// Appelé à chaque image, seulement sur la scène qui affiche la créature.
    var surImage: ((TimeInterval) -> Void)?
    private let calqueDebug = SKNode()

    init(cadreEcran: CGRect) {
        origineEcran = cadreEcran.origin
        super.init(size: cadreEcran.size)
        backgroundColor = .clear
        scaleMode = .resizeFill
        addChild(calqueDebug)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) n'est pas utilisé")
    }

    override func update(_ currentTime: TimeInterval) {
        surImage?(currentTime)
    }

    func versLocal(_ point: CGPoint) -> CGPoint {
        CGPoint(x: point.x - origineEcran.x, y: point.y - origineEcran.y)
    }

    /// Dessine les plateformes en traits verts (mode debug), zone interdite en rouge.
    func dessinerPlateformes(_ plateformes: [Plateforme]) {
        calqueDebug.removeAllChildren()
        for p in plateformes {
            calqueDebug.addChild(trait(de: p.xMin, a: p.xMax, y: p.y, couleur: .systemGreen))
            if let fin = p.finZoneInterdite {
                calqueDebug.addChild(trait(de: p.xMin, a: min(fin, p.xMax), y: p.y, couleur: .systemRed))
            }
        }
    }

    func effacerPlateformes() {
        calqueDebug.removeAllChildren()
    }

    private func trait(de xMin: CGFloat, a xMax: CGFloat, y: CGFloat, couleur: NSColor) -> SKShapeNode {
        let chemin = CGMutablePath()
        chemin.move(to: versLocal(CGPoint(x: xMin, y: y)))
        chemin.addLine(to: versLocal(CGPoint(x: xMax, y: y)))
        let trait = SKShapeNode(path: chemin)
        trait.strokeColor = couleur
        trait.lineWidth = 3
        return trait
    }
}
