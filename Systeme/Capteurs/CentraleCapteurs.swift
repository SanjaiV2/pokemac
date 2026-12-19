// Point d'entrée unique des capteurs : les démarre tous et fait suivre leurs
// événements vers une seule fonction (la console pour l'instant, le cerveau de A ensuite).
// Les temps de repos des micro-réactions sont appliqués ici, pour tous les capteurs.

import Foundation

final class CentraleCapteurs {
    private let emettre: Emetteur
    private var capteurs: [Capteur] = []
    private var repos = ReposMicroReactions()
    private var activite: NSObjectProtocol?
    /// Les capteurs en option, éteints par défaut.
    private lazy var telechargements = CapteurTelechargements { [weak self] in self?.transmettre($0) }
    private lazy var clavier = CapteurClavier { [weak self] in self?.transmettre($0) }

    init(emettre: @escaping Emetteur) {
        self.emettre = emettre
    }

    func demarrer() {
        guard capteurs.isEmpty else { return }
        // Sans ça, macOS met l'app en « App Nap » dès que ses fenêtres sont cachées et
        // retarde ses minuteurs de plusieurs secondes : les relevés (inactivité, plein
        // écran, presse-papiers, caméra) rateraient des événements. La veille du Mac
        // reste autorisée.
        activite = ProcessInfo.processInfo.beginActivity(
            options: [.userInitiatedAllowingIdleSystemSleep], reason: "Capteurs de la créature"
        )
        let e: Emetteur = { [weak self] evenement in self?.transmettre(evenement) }
        capteurs = [
            CapteurAppActive(emettre: e),
            CapteurBatterie(emettre: e),
            CapteurHeure(emettre: e),
            CapteurVeille(emettre: e),
            CapteurInactivite(emettre: e),
            CapteurPleinEcran(emettre: e),
            CapteurCapture(emettre: e),
            CapteurVolumes(emettre: e),
            CapteurSortieAudio(emettre: e),
            CapteurApparence(emettre: e),
            CapteurPressePapiers(emettre: e),
            CapteurCamera(emettre: e),
            CapteurCorbeille(emettre: e),
        ]
        capteurs.forEach { $0.demarrer() }
    }

    /// Allume ou éteint les bonus (sans effet s'ils le sont déjà, ou si la permission manque).
    func activer(telechargements avecTelechargements: Bool, clavier avecClavier: Bool) {
        avecTelechargements ? telechargements.demarrer() : telechargements.arreter()
        avecClavier ? clavier.demarrer() : clavier.arreter()
    }

    func arreter() {
        activer(telechargements: false, clavier: false)
        capteurs.forEach { $0.arreter() }
        capteurs = []
        if let activite { ProcessInfo.processInfo.endActivity(activite) }
        activite = nil
    }

    private func transmettre(_ evenement: EvenementSysteme) {
        if case .microReaction(let type) = evenement, !repos.autoriser(type, maintenant: Date()) {
            #if DEBUG
            print("[Capteurs] \(type) ignorée (temps de repos)")
            #endif
            return
        }
        emettre(evenement)
    }
}
