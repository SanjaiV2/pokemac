// Ce que la mémoire enregistre sur le disque (SwiftData), dans le conteneur de l'app.
// Rien de tout ça ne quitte le Mac (règle d'or 4).
// Les types du Contrat sont stockés sous forme de texte (leur `rawValue`) pour ne pas
// avoir à modifier le Contrat.

import Foundation
import SwiftData

/// Le profil de LA créature (un seul enregistrement).
@Model
final class ProfilStocke {
    var espece: String
    var teinte: String
    var brillante: Bool
    var nom: String
    var anniversaire: Date
    var energie: Int
    var calin: Int
    var sociabilite: Int
    var objetsGagnes: [String]
    var objetsPortes: [String]
    var stade: String
    var joursActifs: Int
    var souvenirs: [SouvenirStocke]

    init(_ p: ProfilCreature) {
        espece = p.espece.rawValue
        teinte = p.couleur.teinte.rawValue
        brillante = p.couleur.brillante
        nom = p.nom
        anniversaire = p.anniversaire
        energie = p.curseurs.energie
        calin = p.curseurs.calin
        sociabilite = p.curseurs.sociabilite
        objetsGagnes = p.objetsGagnes.map(\.rawValue)
        objetsPortes = p.objetsPortes.map(\.rawValue)
        stade = p.stade.rawValue
        joursActifs = p.joursActifs
        souvenirs = p.souvenirs.map(SouvenirStocke.init)
    }

    func mettreAJour(depuis p: ProfilCreature) {
        espece = p.espece.rawValue
        teinte = p.couleur.teinte.rawValue
        brillante = p.couleur.brillante
        nom = p.nom
        anniversaire = p.anniversaire
        energie = p.curseurs.energie
        calin = p.curseurs.calin
        sociabilite = p.curseurs.sociabilite
        objetsGagnes = p.objetsGagnes.map(\.rawValue)
        objetsPortes = p.objetsPortes.map(\.rawValue)
        stade = p.stade.rawValue
        joursActifs = p.joursActifs
        souvenirs = p.souvenirs.map(SouvenirStocke.init)
    }

    /// Relecture vers le type du Contrat. Une valeur illisible (renommée entre deux
    /// versions) retombe sur une valeur par défaut au lieu de perdre tout le profil.
    var profil: ProfilCreature {
        ProfilCreature(
            espece: Espece(rawValue: espece) ?? .toucheATout,
            couleur: Couleur(teinte: Couleur.Teinte(rawValue: teinte) ?? .bleu, brillante: brillante),
            nom: nom,
            anniversaire: anniversaire,
            curseurs: Personnalite(energie: energie, calin: calin, sociabilite: sociabilite),
            objetsGagnes: objetsGagnes.compactMap(Objet.init(rawValue:)),
            objetsPortes: objetsPortes.compactMap(Objet.init(rawValue:)),
            stade: Stade(rawValue: stade) ?? .bebe,
            joursActifs: joursActifs,
            souvenirs: souvenirs.map(\.souvenir)
        )
    }
}

nonisolated struct SouvenirStocke: Codable, Sendable {
    var date: Date
    var texte: String

    init(_ s: Souvenir) {
        date = s.date
        texte = s.texte
    }

    var souvenir: Souvenir { Souvenir(date: date, texte: texte) }
}

/// Une journée d'utilisation : temps éveillé, temps par catégorie d'app, caresses.
/// Seules les catégories sont gardées, jamais le nom des apps.
@Model
final class JourneeStockee {
    @Attribute(.unique) var jour: Date               // minuit (heure locale)
    var secondesEveille: Double = 0                  // Mac éveillé, session ouverte, app lancée
    var secondesParCategorie: [String: Double] = [:] // temps d'usage réel (hors inactivité)
    var caresses: Int?                               // nil tant que A ne fournit pas l'info
    var compteeActive = false                        // le jour actif a été ajouté au profil
    var curseursAppliques = false                    // la journée a fait évoluer les curseurs
    var secondesNuit: Double?                        // usage réel après minuit (bonnet de nuit)
    var secondesMatinTot: Double?                    // usage réel avant 7 h (lunettes de soleil)

    init(jour: Date) {
        self.jour = jour
    }

    var usage: UsageJournee {
        var parCategorie: [CategorieApp: TimeInterval] = [:]
        for (cle, secondes) in secondesParCategorie {
            if let c = CategorieApp(rawValue: cle) { parCategorie[c, default: 0] += secondes }
        }
        return UsageJournee(secondesEveille: secondesEveille, secondesParCategorie: parCategorie, caresses: caresses)
    }
}
