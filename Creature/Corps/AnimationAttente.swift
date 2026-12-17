import Foundation

/// Une petite animation propre à l'espèce, jouée de temps en temps quand elle est debout sans rien faire :
/// une suite de poses, chacune pendant une durée. Elle dépend seulement des dessins disponibles.
struct AnimationAttente: Equatable, Sendable {
    struct Etape: Equatable, Sendable {
        let pose: Pose
        let duree: TimeInterval
    }

    let etapes: [Etape]

    var duree: TimeInterval { etapes.reduce(0) { $0 + $1.duree } }

    /// La pose à ce moment depuis le début ; nil avant le début ou une fois finie.
    func pose(a temps: TimeInterval) -> Pose? {
        guard temps >= 0 else { return nil }
        var fin: TimeInterval = 0
        for etape in etapes {
            fin += etape.duree
            if temps < fin { return etape.pose }
        }
        return nil
    }

    /// L'animation de l'espèce selon ses dessins ; nil si elle n'en a pas (il faut les deux images).
    static func pour(disponibles: Set<Pose>) -> AnimationAttente? {
        func a(_ poses: Pose...) -> Bool { poses.allSatisfy(disponibles.contains) }
        if a(.code1, .code2) {
            return AnimationAttente(etapes: alterner(.code1, .code2))
        }
        if a(.joue1, .joue2) {
            let victoire = a(.victoire) ? [Etape(pose: .victoire, duree: Reglages.dureeVictoire)] : []
            return AnimationAttente(etapes: alterner(.joue1, .joue2) + victoire)
        }
        if a(.lit1, .lit2) {
            // Elle lit, tourne la page, et recommence.
            let page = [Etape(pose: .lit1, duree: Reglages.poseLongueAttente), Etape(pose: .lit2, duree: Reglages.poseCourteAttente)]
            let fois = max(Int((Reglages.dureeAnimationAttente / (Reglages.poseLongueAttente + Reglages.poseCourteAttente)).rounded()), 1)
            return AnimationAttente(etapes: Array(repeating: page, count: fois).flatMap { $0 })
        }
        if a(.baille1, .baille2) {
            return AnimationAttente(etapes: [Etape(pose: .baille1, duree: Reglages.poseLongueAttente),
                                             Etape(pose: .baille2, duree: Reglages.dureeAnimationAttente - Reglages.poseLongueAttente)])
        }
        if a(.bricole1, .bricole2) {
            // Il serre un boulon, la clé tourne, une étincelle : il recommence.
            let tour = [Etape(pose: .bricole1, duree: Reglages.poseCourteAttente), Etape(pose: .bricole2, duree: Reglages.poseCourteAttente)]
            let fois = max(Int((Reglages.dureeAnimationAttente / (Reglages.poseCourteAttente * 2)).rounded()), 1)
            return AnimationAttente(etapes: Array(repeating: tour, count: fois).flatMap { $0 })
        }
        if a(.face, .chante) {
            // Bec fermé, bec ouvert : il chante quelques phrases.
            let phrase = [Etape(pose: .face, duree: Reglages.poseCourteAttente), Etape(pose: .chante, duree: Reglages.poseCourteAttente * 1.5)]
            let fois = max(Int((Reglages.dureeAnimationAttente / (Reglages.poseCourteAttente * 2.5)).rounded()), 1)
            return AnimationAttente(etapes: Array(repeating: phrase, count: fois).flatMap { $0 })
        }
        return nil
    }

    /// Deux images en alternance rapide pendant `dureeAnimationAttente`.
    private static func alterner(_ premiere: Pose, _ seconde: Pose) -> [Etape] {
        let nombre = max(Int((Reglages.dureeAnimationAttente / Reglages.imageRapideAttente).rounded()), 2)
        return (0..<nombre).map { Etape(pose: $0 % 2 == 0 ? premiere : seconde, duree: Reglages.imageRapideAttente) }
    }
}
