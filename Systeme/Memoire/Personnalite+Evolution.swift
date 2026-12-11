// Curseurs de personnalité (énergie, câlin, sociabilité, 0-100).
// Fixés à la naissance selon l'espèce, puis ils bougent doucement selon l'usage :
// au plus ±2 points par curseur et par jour actif. Jamais affichés en chiffres.

import Foundation

/// Ce qui s'est passé pendant une journée (calculé à partir de `JourneeStockee`).
struct UsageJournee: Equatable {
    var secondesEveille: TimeInterval = 0
    var secondesParCategorie: [CategorieApp: TimeInterval] = [:]
    var caresses: Int?

    func secondes(_ categories: CategorieApp...) -> TimeInterval {
        categories.reduce(0) { $0 + (secondesParCategorie[$1] ?? 0) }
    }

    var secondesUsage: TimeInterval { secondesParCategorie.values.reduce(0, +) }
}

enum EvolutionPersonnalite {
    /// Valeurs de départ par espèce.
    /// Provisoire : ces données rejoindront la fiche des espèces (tâche B5).
    static func initiale(pour espece: Espece) -> Personnalite {
        switch espece {
        case .codeur:      Personnalite(energie: 40, calin: 50, sociabilite: 35)
        case .reveur:      Personnalite(energie: 30, calin: 70, sociabilite: 45)
        case .gamer:       Personnalite(energie: 80, calin: 40, sociabilite: 60)
        case .lecteur:     Personnalite(energie: 35, calin: 60, sociabilite: 30)
        case .bavard:      Personnalite(energie: 65, calin: 55, sociabilite: 85)
        case .toucheATout: Personnalite(energie: 55, calin: 55, sociabilite: 55)
        }
    }

    /// Variation voulue pour chaque curseur après une journée (avant plafonnement).
    ///  - Énergie : + avec beaucoup de jeu / musique / vidéo ; − si la journée a été très courte.
    ///  - Sociabilité : + avec beaucoup de messages / réunions ; − si presque aucun échange sur une longue journée.
    ///  - Câlin : + avec des caresses ; − s'il n'y en a eu aucune. Ne bouge pas tant que A ne fournit pas l'info.
    static func variations(_ u: UsageJournee) -> (energie: Int, calin: Int, sociabilite: Int) {
        let heure: TimeInterval = 3600
        let dynamique = u.secondes(.jeu, .musique, .video)
        var energie = dynamique >= 2 * heure ? 2 : dynamique >= heure ? 1 : 0
        if u.secondesUsage < heure { energie -= 1 }

        let echanges = u.secondes(.messages, .reunion)
        var sociabilite = echanges >= 2 * heure ? 2 : echanges >= 0.5 * heure ? 1 : 0
        if echanges < 5 * 60 && u.secondesUsage >= 2 * heure { sociabilite -= 1 }

        let calin: Int
        switch u.caresses {
        case nil: calin = 0
        case let n? where n >= 10: calin = 2
        case let n? where n >= 3: calin = 1
        case 0?: calin = -1
        default: calin = 0
        }
        return (energie, calin, sociabilite)
    }

    /// Applique une journée : chaque curseur bouge d'au plus ±2, et reste dans 0-100.
    static func evoluer(_ p: Personnalite, apres usage: UsageJournee) -> Personnalite {
        let v = variations(usage)
        return Personnalite(
            energie: appliquer(p.energie, v.energie),
            calin: appliquer(p.calin, v.calin),
            sociabilite: appliquer(p.sociabilite, v.sociabilite)
        )
    }

    private static func appliquer(_ valeur: Int, _ variation: Int) -> Int {
        let pas = ReglagesMemoire.pasMaxCurseurParJour
        return min(100, max(0, valeur + min(pas, max(-pas, variation))))
    }
}
