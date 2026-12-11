import AppKit
import QuartzCore

/// Calque sans animation implicite : quand on change sa position à chaque image,
/// il saute directement à la nouvelle valeur (les animations explicites marchent toujours).
class Calque: CALayer {
    override init() {
        super.init()
        contentsScale = NSScreen.main?.backingScaleFactor ?? 2
    }

    override init(layer: Any) {
        super.init(layer: layer)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) n'est pas utilisé")
    }

    override func action(forKey event: String) -> CAAction? { NSNull() }
}

/// Petites images dessinées une fois (texte, symboles, bulles), gardées en cache.
@MainActor
enum Dessin {
    private static var cache: [String: CGImage] = [:]
    private static var echelle: CGFloat { NSScreen.main?.backingScaleFactor ?? 2 }

    /// Un symbole ou un emoji (♥, ★, Z, 🍿…).
    static func symbole(_ texte: String, taille: CGFloat, couleur: NSColor = .labelColor) -> CGImage? {
        let cle = "s|\(texte)|\(taille)|\(couleur)"
        if let image = cache[cle] { return image }
        let attributs: [NSAttributedString.Key: Any] = [
            .font: NSFont.boldSystemFont(ofSize: taille),
            .foregroundColor: couleur,
        ]
        let chaine = NSAttributedString(string: texte, attributes: attributs)
        let image = dessiner(taille: chaine.size()) { _ in chaine.draw(at: .zero) }
        cache[cle] = image
        return image
    }

    /// Une bulle blanche arrondie avec un texte dedans.
    static func bulle(_ texte: String) -> CGImage? {
        let cle = "b|\(texte)"
        if let image = cache[cle] { return image }
        let attributs: [NSAttributedString.Key: Any] = [
            .font: NSFont.boldSystemFont(ofSize: 14),
            .foregroundColor: NSColor.black,
        ]
        let chaine = NSAttributedString(string: texte, attributes: attributs)
        let taille = chaine.size()
        let cadre = CGSize(width: max(taille.width + 16, 28), height: 26)
        let image = dessiner(taille: cadre) { rect in
            let forme = NSBezierPath(roundedRect: rect.insetBy(dx: 1, dy: 1), xRadius: 12, yRadius: 12)
            NSColor(white: 1, alpha: 0.96).setFill()
            forme.fill()
            NSColor(white: 0, alpha: 0.25).setStroke()
            forme.stroke()
            chaine.draw(at: CGPoint(x: (rect.width - taille.width) / 2, y: (rect.height - taille.height) / 2))
        }
        cache[cle] = image
        return image
    }

    private static func dessiner(taille: CGSize, _ dessin: @escaping (CGRect) -> Void) -> CGImage? {
        let image = NSImage(size: taille, flipped: false) { rect in
            dessin(rect)
            return true
        }
        var rect = CGRect(origin: .zero, size: CGSize(width: taille.width * echelle, height: taille.height * echelle))
        return image.cgImage(forProposedRect: &rect, context: nil, hints: nil)
    }

    /// Un calque qui affiche une image à sa taille en points.
    static func calque(image: CGImage?) -> Calque {
        let calque = Calque()
        calque.contents = image
        if let image {
            calque.bounds = CGRect(x: 0, y: 0, width: CGFloat(image.width) / echelle, height: CGFloat(image.height) / echelle)
        }
        return calque
    }
}
