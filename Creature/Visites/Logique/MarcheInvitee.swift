import Foundation

/// La promenade d'une créature en visite : elle marche d'un point à l'autre de l'écran, s'arrête un moment,
/// repart ; elle laisse toujours de la place à la créature de la maison. `x` va de 0 à 1 (le bord gauche au bord droit).
struct MarcheInvitee: Sendable {
    private(set) var x: Double
    private(set) var sens = 1
    private(set) var enMarche = false
    private var cible: Double?
    private var finPause: TimeInterval

    /// `depart` peut être hors de l'écran (-0,05) : elle entre en marchant.
    init(depart: Double, maintenant: TimeInterval) {
        x = depart
        cible = 0.5
        enMarche = true
        finPause = maintenant
        sens = depart < 0.5 ? 1 : -1
    }

    var etat: EtatVisite { EtatVisite(x: min(max(x, 0), 1), sens: sens, anim: enMarche ? "marche" : "repos") }

    /// `vitesse` en part d'écran par seconde ; `hote` : où est la créature de la maison, `ecart` : la place à lui laisser.
    mutating func avancer(dt: TimeInterval, maintenant t: TimeInterval, vitesse: Double, hote: Double?, ecart: Double,
                          hasard: inout some RandomNumberGenerator) {
        if let but = cible {
            let reste = but - x
            let pas = vitesse * dt
            if abs(reste) <= pas {
                x = but
                cible = nil
                enMarche = false
                finPause = t + Double.random(in: 2...6, using: &hasard)
            } else {
                sens = reste > 0 ? 1 : -1
                x += Double(sens) * pas
            }
        } else if t >= finPause {
            cible = Self.choisir(depuis: x, hote: hote, ecart: ecart, hasard: &hasard)
            enMarche = true
        }
    }

    /// Un endroit pas trop près d'où elle est, pas trop près de l'hôte, et toujours dans l'écran.
    static func choisir(depuis x: Double, hote: Double?, ecart: Double, hasard: inout some RandomNumberGenerator) -> Double {
        var meilleur = 0.5
        for _ in 0..<12 {
            let but = Double.random(in: 0.08...0.92, using: &hasard)
            meilleur = but
            let loin = abs(but - x) > 0.12
            let libre = hote.map { abs(but - $0) >= ecart } ?? true
            if loin && libre { return but }
        }
        return meilleur
    }
}
