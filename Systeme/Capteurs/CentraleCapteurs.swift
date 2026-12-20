// Point d'entrée unique des capteurs : les démarre tous et fait suivre leurs
// événements vers une seule fonction (la console pour l'instant, le cerveau de A ensuite).
// Les temps de repos des micro-réactions sont appliqués ici, pour tous les capteurs.

import Foundation

final class CentraleCapteurs {
    private let emettre: Emetteur
    private var capteurs: [Capteur] = []
    private var repos = ReposMicroReactions()
    private var activite: NSObjectProtocol?
    /// Les capteurs qui relèvent à intervalle régulier et n'ont rien à voir quand l'écran est verrouillé.
    private var releves: [Capteur] = []
    private var ecranFerme = EcranFerme()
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
        releves = [CapteurPleinEcran(emettre: e), CapteurPressePapiers(emettre: e), CapteurCamera(emettre: e), CapteurCorbeille(emettre: e)]
        capteurs = [
            CapteurAppActive(emettre: e),
            CapteurBatterie(emettre: e),
            CapteurHeure(emettre: e),
            CapteurVeille(emettre: e),
            CapteurInactivite(emettre: e),
            CapteurCapture(emettre: e),
            CapteurVolumes(emettre: e),
            CapteurSortieAudio(emettre: e),
            CapteurApparence(emettre: e),
        ] + releves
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
        releves = []
        ecranFerme = EcranFerme()
        if let activite { ProcessInfo.processInfo.endActivity(activite) }
        activite = nil
    }

    private func transmettre(_ evenement: EvenementSysteme) {
        // Veille ou écran verrouillé : les relevés s'arrêtent, et reprennent au retour.
        if let ferme = ecranFerme.recevoir(evenement) {
            releves.forEach { ferme ? $0.arreter() : $0.demarrer() }
        }
        if case .microReaction(let type) = evenement, !repos.autoriser(type, maintenant: Date()) {
            #if DEBUG
            print("[Capteurs] \(type) ignorée (temps de repos)")
            #endif
            return
        }
        emettre(evenement)
    }
}

/// Suit la veille et le verrouillage (logique pure, testable).
struct EcranFerme {
    private var raisons: Set<String> = []

    /// Vrai quand l'écran se ferme, faux quand il se rouvre, nil si rien ne change.
    mutating func recevoir(_ evenement: EvenementSysteme) -> Bool? {
        let avant = raisons.isEmpty
        switch evenement {
        case .veille: raisons.insert("veille")
        case .reveil: raisons.remove("veille")
        case .verrouillage: raisons.insert("verrouillage")
        case .deverrouillage: raisons.remove("verrouillage")
        default: return nil
        }
        return raisons.isEmpty == avant ? nil : !raisons.isEmpty
    }
}
