// Compte le temps qui passe à partir des événements des capteurs (logique pure).
//  - temps « éveillé » : Mac éveillé ET session déverrouillée (l'app tourne forcément) ;
//    c'est lui qui décide des « jours actifs » ;
//  - temps d'usage par catégorie : en plus, l'utilisateur n'est pas inactif (2 min sans
//    souris ni clavier). Sert aux curseurs de personnalité et aux statistiques.

import Foundation

struct CompteurActivite {
    /// Ce qu'il faut ajouter à une journée.
    struct Increment: Equatable {
        var jour: Date
        /// Début de la période comptée (sert à savoir si c'était la nuit ou tôt le matin).
        var debut: Date
        var secondesEveille: TimeInterval
        var categorie: CategorieApp?
        var secondesUsage: TimeInterval
    }

    private(set) var eveille = true
    private(set) var deverrouille = true
    private(set) var inactif = false
    private(set) var categorie: CategorieApp?
    private var dernier: Date
    private let calendrier: Calendar

    init(debut: Date, calendrier: Calendar = .current) {
        dernier = debut
        self.calendrier = calendrier
    }

    /// Le temps écoulé depuis le dernier relevé, attribué à la journée où il a commencé
    /// (les relevés sont fréquents, l'erreur autour de minuit est de quelques secondes).
    mutating func avancer(jusqua maintenant: Date) -> Increment? {
        let ecart = maintenant.timeIntervalSince(dernier)
        let debut = dernier
        dernier = maintenant
        // Écart négatif (horloge reculée) ou énorme (veille non signalée) : on ignore.
        guard ecart > 0, ecart <= ReglagesMemoire.ecartMaxComptage, eveille, deverrouille else { return nil }
        let usage = (!inactif && categorie != nil) ? ecart : 0
        return Increment(jour: calendrier.startOfDay(for: debut), debut: debut, secondesEveille: ecart,
                         categorie: usage > 0 ? categorie : nil, secondesUsage: usage)
    }

    /// Met à jour l'état. Toujours appeler `avancer` juste avant, pour clore la période précédente.
    mutating func recevoir(_ evenement: EvenementSysteme) {
        switch evenement {
        case .veille: eveille = false
        case .reveil: eveille = true
        case .verrouillage: deverrouille = false
        case .deverrouillage: deverrouille = true
        case .inactivite: inactif = true
        case .retourUtilisateur: inactif = false
        case .appActive(let c): categorie = c
        default: break
        }
    }
}
