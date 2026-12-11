// Base commune des capteurs de B.
// Chaque capteur observe une chose du Mac et émet des `EvenementSysteme` (Contrat).

import Foundation

/// Fonction qui reçoit les événements produits par les capteurs (toujours appelée sur le fil principal).
typealias Emetteur = @MainActor (EvenementSysteme) -> Void

protocol Capteur: AnyObject {
    func demarrer()
    func arreter()
}

/// Chiffres des capteurs.
/// Provisoire : ils rejoindront `Commun/Reglages.swift` (fichier commun, PR séparée avec A).
enum ReglagesCapteurs {
    /// Seuils de batterie (%), du plus haut au plus bas.
    static let seuilsBatterie = [20, 10, 5]
    /// Paliers d'inactivité (secondes).
    static let paliersInactivite = [120, 300, 600]
    /// Absence à partir de laquelle le retour est « après longue absence » (4 h).
    static let absenceLongue: TimeInterval = 4 * 3600
    /// Fréquence de relevé de l'inactivité quand on est actif / déjà inactif.
    static let releveInactiviteActif: TimeInterval = 10
    static let releveInactiviteInactif: TimeInterval = 1
    /// Fréquence de relevé du plein écran et du micro.
    static let relevePleinEcran: TimeInterval = 2
    /// Fréquence de relevé de l'heure.
    static let releveHeure: TimeInterval = 30

    /// Temps de repos par micro-réaction (cahier des charges). Absent = pas de repos.
    static let reposMicroReactions: [MicroReaction: TimeInterval] = [
        .telechargement: 2 * 60,
        .capture: 60,
        .cleUSB: 5 * 60,
        .airpods: 10 * 60,
        .camera: 10 * 60,
        .copierColler: 3 * 60,
        // .themeSombre, .reveilSysteme : aucun repos
    ]
    /// Fréquence de relevé du presse-papiers (on ne lit qu'un compteur, jamais le contenu).
    static let relevePressePapiers: TimeInterval = 1
    /// Fréquence de relevé de l'état des caméras.
    static let releveCamera: TimeInterval = 2
}
