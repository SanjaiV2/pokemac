import AppKit

/// Point d'entrée de l'app : branche les deux moitiés (A = la créature, B = les systèmes).
@main
@MainActor
enum PokeMacApp {
    static func main() {
        let app = NSApplication.shared
        let delegue = DelegueApp()
        app.delegate = delegue
        app.run()
    }
}

@MainActor
final class DelegueApp: NSObject, NSApplicationDelegate {
    private let creature = ControleurCreature()
    // Provisoire : remplacé par la fiche et le menu de B.
    private lazy var menuProvisoire = MenuProvisoire(creature: creature)
    private let accueil = FenetreAccueil()
    /// Les capteurs de B : leurs événements vont au cerveau de la créature.
    private lazy var capteurs = CentraleCapteurs { [weak self] evenement in self?.creature.recevoir(evenement) }

    func applicationDidFinishLaunching(_ notification: Notification) {
        creature.surDemande = { [weak self] demande in self?.menuProvisoire.repondre(demande) }
        // Premier lancement : l'écran d'accueil (profil provisoire en attendant la mémoire de B).
        if let profil = StockageProvisoire.charger() {
            naitre(profil, nouvelle: false)
        } else {
            accueil.ouvrir { [weak self] profil in
                StockageProvisoire.enregistrer(profil)
                self?.naitre(profil, nouvelle: true)
            }
        }
    }

    private func naitre(_ profil: ProfilCreature, nouvelle: Bool) {
        creature.appliquer(profil)
        creature.demarrer()
        capteurs.demarrer()
        if nouvelle { creature.direBulle(profil.couleur.brillante ? "✨" : "👋") }
    }
}
