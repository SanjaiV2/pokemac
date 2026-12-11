// Capture d'écran → `microReaction(.capture)`.
// On demande à Spotlight de nous prévenir quand un nouveau fichier marqué « capture
// d'écran » apparaît. Aucune permission. On ne lit ni le nom, ni l'image : seulement
// le fait qu'une capture vient d'être ajoutée.

import Foundation

final class CapteurCapture: Capteur {
    private let emettre: Emetteur
    private let requete = NSMetadataQuery()
    private var observateur: NSObjectProtocol?

    init(emettre: @escaping Emetteur) {
        self.emettre = emettre
    }

    func demarrer() {
        requete.predicate = NSPredicate(format: "kMDItemIsScreenCapture == 1")
        requete.searchScopes = [NSMetadataQueryUserHomeScope, NSMetadataQueryLocalComputerScope]
        requete.notificationBatchingInterval = 1
        // Les captures déjà présentes au lancement ne comptent pas : seuls les ajouts
        // signalés ensuite (« mise à jour ») déclenchent la réaction.
        observateur = NotificationCenter.default.addObserver(
            forName: .NSMetadataQueryDidUpdate, object: requete, queue: .main
        ) { [weak self] note in
            let ajouts = (note.userInfo?[NSMetadataQueryUpdateAddedItemsKey] as? [Any])?.count ?? 0
            guard ajouts > 0 else { return }
            MainActor.assumeIsolated { self?.emettre(.microReaction(.capture)) }
        }
        requete.start()
    }

    func arreter() {
        requete.stop()
        if let observateur { NotificationCenter.default.removeObserver(observateur) }
        observateur = nil
    }
}
