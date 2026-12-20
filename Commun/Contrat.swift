// Contrat entre A (créature) et B (systèmes).
// A et B ne se parlent QUE par ce fichier. Il ne change que d'accord ensemble,
// par une pull request à part et courte.

import Foundation

// MARK: - Événements envoyés par B (les systèmes) → consommés par A (le cerveau)

enum EvenementSysteme: Sendable, Equatable {
    case appActive(categorie: CategorieApp)      // 11 catégories
    case batterie(niveau: Int, branche: Bool)    // seuils 20 / 10 / 5 %
    case creneauHoraire(Creneau)                 // matin, midi, soir, nuit, tardNuit
    case inactivite(secondes: Int)               // 120, 300, 600
    case retourUtilisateur(apresLongueAbsence: Bool)
    case veille, reveil, verrouillage, deverrouillage
    case pleinEcran(actif: Bool)
    case reunion(actif: Bool)
    case nePasDeranger(actif: Bool)
    case microReaction(MicroReaction)
    case frappeRapide, rageClavier               // seulement si permission clavier accordée
}

// MARK: - Modèle partagé (B le possède et le stocke ; A le lit)

struct ProfilCreature: Sendable, Equatable {
    var espece: Espece                 // 6 espèces
    var couleur: Couleur               // 8 teintes, variante brillante 1/50
    var nom: String
    var anniversaire: Date             // = date du premier lancement
    var curseurs: Personnalite         // énergie, câlin, sociabilité (0-100)
    var objetsGagnes: [Objet]
    var objetsPortes: [Objet]          // 1 tête + 1 accessoire (2 dès stade adulte)
    var stade: Stade                   // bebe, jeune (adulte/ancienne : V2-V3)
    var joursActifs: Int
    var souvenirs: [Souvenir]          // 10 derniers événements marquants
}

// MARK: - Types de support
// PROPOSITION de B — à valider avec A. Le squelette ci-dessus les utilisait sans
// les définir ; ils sont ici dans leur forme minimale pour que le projet compile.

enum CategorieApp: String, Sendable, CaseIterable {
    case code, navigation, video, musique, messages, crea, bureautique, jeu,
         reunion, finderReglages, inconnue
}

enum Creneau: String, Sendable, CaseIterable {
    case matin      // 6 h - 9 h
    case midi       // 12 h - 13 h 30
    case soir       // 23 h - 0 h
    case nuit       // 0 h - 2 h
    case tardNuit   // après 2 h
}

enum MicroReaction: String, Sendable, CaseIterable {
    case telechargement, capture, cleUSB, airpods, themeSombre, copierColler,
         camera, reveilSysteme, corbeilleVidee
}

enum Espece: String, Sendable, CaseIterable {
    case codeur, reveur, gamer, lecteur, bavard, toucheATout
}

struct Couleur: Sendable, Equatable {
    enum Teinte: String, Sendable, CaseIterable {   // noms provisoires
        case rouge, orange, jaune, vert, bleu, violet, rose, gris
    }
    var teinte: Teinte
    var brillante: Bool                             // 1 chance sur 50
}

struct Personnalite: Sendable, Equatable {
    var energie: Int      // 0-100
    var calin: Int        // 0-100
    var sociabilite: Int  // 0-100
}

enum Objet: String, Sendable, CaseIterable {
    case bonnetDeNuit, lunettesDeSoleil, echarpe, badgeAmi, ballon
    // V2
    case casqueAudio, couronne, plante, bonnetDeNoel, citrouille
}

enum Stade: String, Sendable, CaseIterable {
    case bebe, jeune, adulte, ancienne
}

struct Souvenir: Sendable, Equatable {
    var date: Date
    var texte: String
}

// MARK: - États de la créature (produits par A, affichés par la fiche de B)
// Proposés par A, validés par B le 2026-12-11.

enum EtatCreature: String, Sendable {
    case marche, saute, tombe, assise, dort, joue, visite
}

enum Humeur: String, Sendable {
    case fatiguee, excitee, boudeuse, contente, concentree, ennuyee, normale
}

// MARK: - Demandes de A → B affiche l'interface
// Proposées par A, validées par B le 2026-12-11.

enum DemandeCreature: Equatable, Sendable {
    /// Double-clic sur la créature : ouvrir sa fiche à côté d'elle (x, y en coordonnées globales).
    case ouvrirFiche(x: Double, y: Double)
    /// Clic droit sur la créature : ouvrir le menu (cacher 1 h, dormir, réglages, quitter).
    case ouvrirMenu(x: Double, y: Double)
}
