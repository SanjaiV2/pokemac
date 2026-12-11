// Veille / réveil du Mac et verrouillage / déverrouillage de la session.
// Uniquement des notifications système, aucun relevé régulier.

import AppKit

final class CapteurVeille: Capteur {
    private let emettre: Emetteur
    private var observateurs: [(NotificationCenter, NSObjectProtocol)] = []

    init(emettre: @escaping Emetteur) {
        self.emettre = emettre
    }

    func demarrer() {
        let espace = NSWorkspace.shared.notificationCenter
        let distribue = DistributedNotificationCenter.default()
        let abonnements: [(NotificationCenter, Notification.Name, EvenementSysteme)] = [
            (espace, NSWorkspace.willSleepNotification, .veille),
            (espace, NSWorkspace.didWakeNotification, .reveil),
            (distribue, Notification.Name("com.apple.screenIsLocked"), .verrouillage),
            (distribue, Notification.Name("com.apple.screenIsUnlocked"), .deverrouillage),
        ]
        observateurs = abonnements.map { centre, nom, evenement in
            (centre, centre.addObserver(forName: nom, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.emettre(evenement) }
            })
        }
    }

    func arreter() {
        observateurs.forEach { $0.0.removeObserver($0.1) }
        observateurs = []
    }
}
