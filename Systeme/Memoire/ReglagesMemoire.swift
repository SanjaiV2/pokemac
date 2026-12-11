// Chiffres de la mémoire.
// Provisoire : ils rejoindront `Commun/Reglages.swift` (fichier commun, PR séparée avec A).

import Foundation

enum ReglagesMemoire {
    /// Un « jour actif » = au moins 30 min de Mac éveillé avec l'app ouverte.
    static let seuilJourActif: TimeInterval = 30 * 60
    /// Un curseur de personnalité bouge d'au plus 2 points par jour.
    static let pasMaxCurseurParJour = 2
    /// Nombre de souvenirs gardés.
    static let nombreSouvenirs = 10
    /// Durée de conservation des statistiques d'usage (jours).
    static let conservationStats = 90
    /// Fréquence d'enregistrement du temps qui passe.
    static let intervalleComptage: TimeInterval = 60
    /// Au-delà, un écart entre deux relevés est considéré comme une veille non signalée
    /// et n'est pas compté.
    static let ecartMaxComptage: TimeInterval = 10 * 60
    /// Chance d'avoir la variante brillante à la naissance (1 sur 50).
    static let chanceBrillante = 50
}
