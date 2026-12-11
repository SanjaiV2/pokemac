// Base commune des capteurs de B.
// Chaque capteur observe une chose du Mac et émet des `EvenementSysteme` (Contrat).

import Foundation

/// Fonction qui reçoit les événements produits par les capteurs (toujours appelée sur le fil principal).
typealias Emetteur = @MainActor (EvenementSysteme) -> Void

protocol Capteur: AnyObject {
    func demarrer()
    func arreter()
}
