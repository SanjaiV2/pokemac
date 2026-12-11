// Point d'entrée unique des capteurs : les démarre tous et fait suivre leurs
// événements vers une seule fonction (la console pour l'instant, le cerveau de A ensuite).

import Foundation

final class CentraleCapteurs {
    private let emettre: Emetteur
    private var capteurs: [Capteur] = []

    init(emettre: @escaping Emetteur) {
        self.emettre = emettre
    }

    func demarrer() {
        guard capteurs.isEmpty else { return }
        let e = emettre
        capteurs = [
            CapteurAppActive(emettre: e),
            CapteurBatterie(emettre: e),
            CapteurHeure(emettre: e),
            CapteurVeille(emettre: e),
            CapteurInactivite(emettre: e),
            CapteurPleinEcran(emettre: e),
        ]
        capteurs.forEach { $0.demarrer() }
    }

    func arreter() {
        capteurs.forEach { $0.arreter() }
        capteurs = []
    }
}
