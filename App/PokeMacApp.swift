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

    func applicationDidFinishLaunching(_ notification: Notification) {
        creature.surDemande = { [weak self] demande in self?.menuProvisoire.repondre(demande) }
        creature.demarrer()
    }
}
