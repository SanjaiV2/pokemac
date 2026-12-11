// Inactivité → `inactivite(secondes:)` à 2, 5 et 10 min, puis `retourUtilisateur`.
// On demande à macOS depuis combien de temps il n'y a eu ni clic, ni touche, ni
// mouvement de souris : on ne sait jamais QUELLE touche, ni où. Aucune permission.

import AppKit
import CoreGraphics

final class CapteurInactivite: Capteur {
    private let emettre: Emetteur
    private var minuteur: Timer?
    private var suivi = SuiviInactivite()
    private var intervalle: TimeInterval = 0

    init(emettre: @escaping Emetteur) {
        self.emettre = emettre
    }

    func demarrer() {
        relever()
    }

    func arreter() {
        minuteur?.invalidate()
        minuteur = nil
        intervalle = 0
    }

    private func relever() {
        let secondes = CGEventSource.secondsSinceLastEventType(
            .combinedSessionState, eventType: CGEventType(rawValue: ~0)!  // tout type d'entrée
        )
        suivi.observer(secondes: secondes, maintenant: Date()).forEach(emettre)
        // Actif : relevé lent. Inactif : relevé rapide pour réagir vite au retour.
        let voulu = suivi.inactif ? ReglagesCapteurs.releveInactiviteInactif : ReglagesCapteurs.releveInactiviteActif
        if voulu != intervalle { programmer(voulu) }
    }

    private func programmer(_ intervalle: TimeInterval) {
        minuteur?.invalidate()
        self.intervalle = intervalle
        let t = Timer.scheduledTimer(withTimeInterval: intervalle, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.relever() }
        }
        t.tolerance = intervalle / 5
        minuteur = t
    }
}

/// Décide quand émettre (logique pure, testable).
struct SuiviInactivite {
    private var palierAtteint: Int?
    private var debutAbsence: Date?

    var inactif: Bool { palierAtteint != nil }

    mutating func observer(secondes: TimeInterval, maintenant: Date) -> [EvenementSysteme] {
        let paliers = ReglagesCapteurs.paliersInactivite
        // Retour : une entrée a eu lieu alors qu'on était inactif.
        if palierAtteint != nil, secondes < TimeInterval(paliers.first!) {
            let absence = maintenant.timeIntervalSince(debutAbsence ?? maintenant) - secondes
            palierAtteint = nil
            debutAbsence = nil
            return [.retourUtilisateur(apresLongueAbsence: absence >= ReglagesCapteurs.absenceLongue)]
        }
        // Le plus haut palier franchi (après une veille, on saute directement à 10 min).
        guard let palier = paliers.last(where: { secondes >= TimeInterval($0) }),
              palier > (palierAtteint ?? 0) else { return [] }
        if palierAtteint == nil { debutAbsence = maintenant.addingTimeInterval(-secondes) }
        palierAtteint = palier
        return [.inactivite(secondes: palier)]
    }
}
