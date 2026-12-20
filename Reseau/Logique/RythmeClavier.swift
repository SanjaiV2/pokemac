// Le rythme de frappe, et rien d'autre : combien de touches, jamais lesquelles.
// Seule exception, demandée par la « rage clavier » : est-ce la même touche que la précédente ?

import Foundation

struct RythmeClavier {
    private var frappes: [TimeInterval] = []
    private var repetitions: [TimeInterval] = []

    /// `memeTouche` : vrai si c'est encore la touche d'avant, ou le retour arrière.
    mutating func frapper(a t: TimeInterval, memeTouche: Bool) -> EvenementSysteme? {
        if memeTouche { repetitions.append(t) } else { repetitions = [] }
        repetitions.removeAll { t - $0 > ReglagesReseau.rageDuree }
        if repetitions.count >= ReglagesReseau.rageRepetitions {
            repetitions = []
            frappes = []
            return .rageClavier
        }
        frappes.append(t)
        frappes.removeAll { t - $0 > ReglagesReseau.frappeDuree }
        guard let premiere = frappes.first, t - premiere >= ReglagesReseau.frappeDuree * 0.95,
              Double(frappes.count) >= ReglagesReseau.frappeTouchesParSeconde * ReglagesReseau.frappeDuree
        else { return nil }
        frappes = []
        return .frappeRapide
    }
}
