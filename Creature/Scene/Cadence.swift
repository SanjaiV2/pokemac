import Foundation

/// À quel rythme travailler selon ce qu'elle fait : plus il se passe de choses, plus c'est fluide ;
/// immobile et loin de la souris, presque rien. Swift pur.
enum Cadence {
    /// Images calculées par seconde.
    static func images(saute: Bool, bouge: Bool, sourisProche: Bool, dort: Bool) -> Int {
        if saute, !dort { return Reglages.imagesParSeconde }
        if bouge || sourisProche { return Reglages.imagesParSecondeCalme }
        return dort ? Reglages.imagesParSecondeSommeil : Reglages.imagesParSecondeRepos
    }

    /// La plus longue étape de physique autorisée (un à-coup du Mac ne doit pas la faire sauter d'un coup).
    static func etapeMax(images: Int) -> TimeInterval {
        max(1 / 20, 1.5 / Double(images))
    }

    /// Lectures de la position des fenêtres par seconde : moins souvent quand rien ne bouge depuis un moment.
    static func lecturesFenetres(calmeDepuis: TimeInterval) -> Double {
        calmeDepuis < Reglages.delaiFenetresCalmes ? Reglages.lecturesFenetresParSeconde : Reglages.lecturesFenetresCalmes
    }
}
