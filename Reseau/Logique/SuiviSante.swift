// Les rappels de santé, tous éteints par défaut : pause après 90 min, eau toutes les 2 h, yeux toutes
// les 20 min. Ne compte que le temps réellement passé devant l'écran. Logique pure.

import Foundation

struct SuiviSante {
    var actifs: Set<RappelSante> = [] {
        didSet { for r in actifs.subtracting(oldValue) { cumul[r] = 0 } }   // rallumé : on repart de zéro
    }
    private var cumul: [RappelSante: TimeInterval] = [:]
    private var absentDepuis: Date?
    private var dernier: Date?

    /// Appelé toutes les minutes environ ; rend au plus un rappel (le plus important d'abord).
    mutating func avancer(maintenant: Date, present: Bool) -> RappelSante? {
        defer { dernier = maintenant }
        guard let dernier else { return nil }
        let ecart = maintenant.timeIntervalSince(dernier)
        guard present else {
            let debut = absentDepuis ?? maintenant
            absentDepuis = debut
            if maintenant.timeIntervalSince(debut) >= ReglagesReseau.pauseQuiCompte {
                cumul[.pause] = 0
                cumul[.yeux] = 0
            }
            return nil
        }
        absentDepuis = nil
        // Un grand trou (veille) vaut une pause, pas du temps d'écran.
        guard ecart > 0, ecart < ReglagesReseau.pauseQuiCompte else {
            cumul = [:]
            return nil
        }
        for r in actifs { cumul[r, default: 0] += ecart }
        for r in RappelSante.allCases where actifs.contains(r) && cumul[r, default: 0] >= ReglagesReseau.intervalleRappel[r] ?? .infinity {
            cumul[r] = 0
            if r == .pause { cumul[.yeux] = 0 }   // s'étirer repose aussi les yeux
            return r
        }
        return nil
    }
}
