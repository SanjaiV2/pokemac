import AppKit
import QuartzCore

/// Calque sans animation implicite : quand on change sa position à chaque image,
/// il saute directement à la nouvelle valeur (les animations explicites marchent toujours).
nonisolated class Calque: CALayer {
    override init() {
        super.init()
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
    /// Bulle de nuit (comme l'écran d'accueil) : fond indigo, texte clair arrondi, petite pointe vers la créature.
    static func bulle(_ texte: String) -> CGImage? {
        let cle = "b|\(texte)"
        if let image = cache[cle] { return image }
        let base = NSFont.systemFont(ofSize: 14, weight: .bold)
        let police = base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: 14) } ?? base
        let attributs: [NSAttributedString.Key: Any] = [
            .font: police,
            .foregroundColor: NSColor(red: 0.949, green: 0.941, blue: 1, alpha: 1),
        ]
        let chaine = NSAttributedString(string: texte, attributes: attributs)
        let taille = chaine.size()
        let pointe: CGFloat = 6
        let cadre = CGSize(width: max(taille.width + 18, 30), height: 26 + pointe)
        let image = dessiner(taille: cadre) { rect in
            let corps = CGRect(x: 1, y: pointe, width: rect.width - 2, height: rect.height - pointe - 1)
            let forme = NSBezierPath(roundedRect: corps, xRadius: 12, yRadius: 12)
            forme.move(to: CGPoint(x: rect.midX - 5, y: pointe + 0.5))
            forme.line(to: CGPoint(x: rect.midX, y: 1))
            forme.line(to: CGPoint(x: rect.midX + 5, y: pointe + 0.5))
            forme.close()
            NSColor(red: 0.157, green: 0.165, blue: 0.314, alpha: 0.97).setFill()
            forme.fill()
            NSColor(white: 1, alpha: 0.14).setStroke()
            NSBezierPath(roundedRect: corps.insetBy(dx: 0.5, dy: 0.5), xRadius: 11.5, yRadius: 11.5).stroke()
            chaine.draw(at: CGPoint(x: (rect.width - taille.width) / 2, y: corps.minY + (corps.height - taille.height) / 2))
        }
        cache[cle] = image
        return image
    }

    /// Une petite pancarte de bois plantée au sol, avec un texte (le statut d'un ami).
    static func pancarte(_ texte: String) -> CGImage? {
        let cle = "p|\(texte)"
        if let image = cache[cle] { return image }
        let police = NSFont.systemFont(ofSize: 11, weight: .semibold)
        let arrondie = police.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: 11) } ?? police
        let chaine = NSAttributedString(string: texte, attributes: [
            .font: arrondie, .foregroundColor: NSColor(red: 0.23, green: 0.13, blue: 0.09, alpha: 1),
        ])
        let taille = chaine.size()
        let cadre = CGSize(width: ceil(taille.width) + 18, height: 40)
        let image = dessiner(taille: cadre) { rect in
            NSColor(red: 0.45, green: 0.27, blue: 0.16, alpha: 1).setFill()
            NSBezierPath(rect: CGRect(x: rect.midX - 2.5, y: 0, width: 5, height: 20)).fill()
            let planche = NSBezierPath(roundedRect: CGRect(x: 1, y: 15, width: rect.width - 2, height: 23), xRadius: 4, yRadius: 4)
            NSColor(red: 0.89, green: 0.70, blue: 0.46, alpha: 1).setFill()
            planche.fill()
            NSColor(red: 0.45, green: 0.27, blue: 0.16, alpha: 1).setStroke()
            planche.lineWidth = 1.5
            planche.stroke()
            chaine.draw(at: CGPoint(x: (rect.width - taille.width) / 2, y: 15 + (23 - taille.height) / 2))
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

    /// Un calque qui affiche une image. Sur un écran Retina, `dessiner` rend déjà deux fois plus de pixels que
    /// demandé : les bulles de la créature sont réglées pour ; `exacte` donne la vraie taille en points.
    static func calque(image: CGImage?, exacte: Bool = false) -> Calque {
        let echelle = exacte ? self.echelle * self.echelle : self.echelle
        let calque = Calque()
        calque.contentsScale = echelle
        calque.contents = image
        if let image {
            calque.bounds = CGRect(x: 0, y: 0, width: CGFloat(image.width) / echelle, height: CGFloat(image.height) / echelle)
        }
        return calque
    }
}
