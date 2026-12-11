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
    /// La mémoire locale de B (SwiftData, sur le Mac uniquement) : profil, jours actifs, curseurs, stats.
    private let memoire = DelegueApp.ouvrirMemoire()
    /// Les capteurs de B : leurs événements vont au cerveau de la créature et à la mémoire.
    private lazy var capteurs = CentraleCapteurs { [weak self] evenement in
        self?.creature.recevoir(evenement)
        self?.memoire?.recevoir(evenement)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        creature.surDemande = { [weak self] demande in self?.menuProvisoire.repondre(demande) }
        creature.surCaresse = { [weak self] in self?.memoire?.noterCaresse() }
        menuProvisoire.surEffacerProfil = { [weak self] in self?.memoire?.effacerProfil() }
        memoire?.demarrer()
        // Une créature née avec l'ancien stockage provisoire passe dans la mémoire (une seule fois).
        if let memoire, memoire.profil == nil, let ancien = StockageProvisoire.charger() {
            memoire.reprendre(ancien)
            if memoire.profil != nil { StockageProvisoire.effacer() }
        }
        // Profil existant (curseurs, objets, souvenirs) : elle revient. Sinon, l'écran d'accueil.
        if let profil = memoire?.profil {
            naitre(profil, nouvelle: false)
        } else {
            accueil.ouvrir { [weak self] choix in
                guard let self else { return }
                let profil = self.memoire?.creerProfil(espece: choix.espece, teinte: choix.teinte, nom: choix.nom)
                    // Mémoire illisible : elle vit quand même, mais ne sera pas gardée.
                    ?? Naissance.profil(espece: choix.espece, nom: choix.nom, teinte: choix.teinte,
                                        brillante: false, le: Date())
                self.naitre(profil, nouvelle: true)
            }
        }
    }

    private static func ouvrirMemoire() -> Memoire? {
        do {
            return try Memoire()
        } catch {
            print("[Mémoire] base locale impossible à ouvrir : \(error)")
            return nil
        }
    }

    private func naitre(_ profil: ProfilCreature, nouvelle: Bool) {
        creature.appliquer(profil)
        creature.demarrer()
        capteurs.demarrer()
        if nouvelle { creature.direBulle(profil.couleur.brillante ? "✨" : "👋") }
    }
}
