// Entre les capteurs et le cerveau de A : coupe les familles de réactions désactivées dans les
// réglages. La mémoire, elle, reçoit toujours les vrais événements (statistiques justes).
// Ne coupe jamais le sommeil, le plein écran, la veille ni le verrouillage.

import Foundation

struct FiltreReactions {
    private(set) var preferences: PreferencesUtilisateur
    private var derniereCategorie: CategorieApp?
    private var enReunion = false
    private var derniereBatterie: (niveau: Int, branche: Bool)?

    init(preferences: PreferencesUtilisateur = PreferencesUtilisateur()) {
        self.preferences = preferences
    }

    /// Ce qu'il faut faire pour que le cerveau suive tout de suite de nouveaux réglages.
    struct Rattrapage: Equatable {
        var evenements: [EvenementSysteme] = []
        /// Famille « heure » coupée : le cerveau doit oublier le créneau en cours.
        var oublierCreneau = false
        /// Famille « heure » rétablie ou heure de coucher changée : relire le créneau maintenant.
        var relireCreneau = false
    }

    /// Un événement des capteurs → ce qui part vers le cerveau (nil = famille coupée).
    mutating func filtrer(_ evenement: EvenementSysteme) -> EvenementSysteme? {
        switch evenement {
        case .appActive(let categorie):
            derniereCategorie = categorie
            return .appActive(categorie: preferences.categorieVue(categorie))
        case .reunion(let actif):
            enReunion = actif
            return preferences.estActive(.reunion) ? evenement : nil
        case let .batterie(niveau, branche):
            derniereBatterie = (niveau, branche)
            return preferences.estActive(.batterie) ? evenement : nil
        case .creneauHoraire:
            return preferences.estActive(.heure) ? evenement : nil
        case .microReaction, .frappeRapide, .rageClavier:
            return preferences.estActive(.microReactions) ? evenement : nil
        default:
            return evenement
        }
    }

    /// Change les réglages et dit quoi renvoyer au cerveau pour qu'il suive sans attendre.
    mutating func changer(pour nouvelles: PreferencesUtilisateur) -> Rattrapage {
        let anciennes = preferences
        preferences = nouvelles
        var r = Rattrapage()

        if let categorie = derniereCategorie, anciennes.categorieVue(categorie) != nouvelles.categorieVue(categorie) {
            r.evenements.append(.appActive(categorie: nouvelles.categorieVue(categorie)))
        }
        if enReunion, anciennes.estActive(.reunion) != nouvelles.estActive(.reunion) {
            r.evenements.append(.reunion(actif: nouvelles.estActive(.reunion)))
        }
        if let batterie = derniereBatterie, anciennes.estActive(.batterie) != nouvelles.estActive(.batterie) {
            // Coupée : batterie pleine (elle se relève, sans réaction). Rétablie : le vrai niveau.
            r.evenements.append(nouvelles.estActive(.batterie)
                ? .batterie(niveau: batterie.niveau, branche: batterie.branche)
                : .batterie(niveau: 100, branche: batterie.branche))
        }
        if !nouvelles.estActive(.heure) {
            r.oublierCreneau = anciennes.estActive(.heure)
        } else if !anciennes.estActive(.heure) || anciennes.heureCoucher != nouvelles.heureCoucher {
            r.relireCreneau = true
        }
        return r
    }
}
