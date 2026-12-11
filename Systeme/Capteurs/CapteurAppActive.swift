// App au premier plan → `appActive(categorie:)`.
// Émis seulement quand la catégorie change (passer de Xcode à VS Code ne dit rien).
// On ne lit que l'identifiant de l'app, jamais le contenu de ses fenêtres.

import AppKit

final class CapteurAppActive: Capteur {
    private let emettre: Emetteur
    private var observateur: NSObjectProtocol?
    private var derniere: CategorieApp?

    init(emettre: @escaping Emetteur) {
        self.emettre = emettre
    }

    func demarrer() {
        observateur = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            let identifiant = app?.bundleIdentifier
            MainActor.assumeIsolated { self?.signaler(identifiant) }
        }
        signaler(NSWorkspace.shared.frontmostApplication?.bundleIdentifier)
    }

    func arreter() {
        if let observateur { NSWorkspace.shared.notificationCenter.removeObserver(observateur) }
        observateur = nil
    }

    private func signaler(_ identifiant: String?) {
        // Cliquer sur la créature active notre propre app : ce n'est pas un changement d'activité.
        guard identifiant != Bundle.main.bundleIdentifier else { return }
        let categorie = ClassificateurApp.categorie(de: identifiant)
        guard categorie != derniere else { return }
        derniere = categorie
        emettre(.appActive(categorie: categorie))
    }
}
