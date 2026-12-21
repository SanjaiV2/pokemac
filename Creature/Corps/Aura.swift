import AppKit
import QuartzCore

/// L'aura de l'Ancienne (180 jours actifs) : une lueur de sa teinte qui respire derrière elle. Dessinée en code.
extension Apparence {
    private static let nomAura = "aura"

    func aura(_ visible: Bool, couleur: NSColor) {
        racine.sublayers?.filter { $0.name == Self.nomAura }.forEach { $0.removeFromSuperlayer() }
        guard visible else { return }
        let cote = Reglages.tailleCreature * 1.9
        let lueur = CAGradientLayer()
        lueur.name = Self.nomAura
        lueur.type = .radial
        lueur.colors = [couleur.withAlphaComponent(0.5).cgColor, couleur.withAlphaComponent(0.18).cgColor, couleur.withAlphaComponent(0).cgColor]
        lueur.locations = [0, 0.45, 1]
        lueur.startPoint = CGPoint(x: 0.5, y: 0.5)
        lueur.endPoint = CGPoint(x: 1, y: 1)
        lueur.bounds = CGRect(x: 0, y: 0, width: cote, height: cote)
        lueur.position = CGPoint(x: Reglages.tailleCreature / 2, y: Reglages.tailleCreature * 0.45)
        lueur.zPosition = -1
        racine.insertSublayer(lueur, at: 0)
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        let respire = CABasicAnimation(keyPath: "opacity")
        respire.fromValue = 0.55
        respire.toValue = 1
        respire.duration = 2.4
        respire.autoreverses = true
        respire.repeatCount = .infinity
        respire.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        lueur.add(respire, forKey: "respire")
    }
}
