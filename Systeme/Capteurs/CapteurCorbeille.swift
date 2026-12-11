// Corbeille vidée → `microReaction(.corbeilleVidee)`.
// Le bac à sable interdit de lire le contenu de ~/.Trash, mais pas ses métadonnées :
// le nombre de liens du dossier vaut 2 + son nombre d'éléments. On relève ce nombre toutes
// les quelques secondes, sans jamais lire le nom d'un fichier. Aucune permission demandée.

import Foundation

final class CapteurCorbeille: Capteur {
    private let emettre: Emetteur
    private var minuteur: Timer?
    private var suivi = SuiviCorbeille()
    private let chemin: String

    init(emettre: @escaping Emetteur) {
        self.emettre = emettre
        // Dans le bac à sable, NSHomeDirectory() est le dossier du conteneur : on prend le vrai.
        let home = getpwuid(getuid()).map { String(cString: $0.pointee.pw_dir) } ?? NSHomeDirectory()
        chemin = home + "/.Trash"
    }

    func demarrer() {
        guard minuteur == nil else { return }
        relever()
        let t = Timer.scheduledTimer(withTimeInterval: ReglagesCapteurs.releveCorbeille, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.relever() }
        }
        t.tolerance = 1
        minuteur = t
    }

    func arreter() {
        minuteur?.invalidate()
        minuteur = nil
    }

    private func relever() {
        guard let elements = Self.nombreElements(chemin) else { return }
        if suivi.observer(elements: elements) { emettre(.microReaction(.corbeilleVidee)) }
    }

    /// Nombre d'éléments d'un dossier d'après ses métadonnées (nil si illisible).
    nonisolated static func nombreElements(_ chemin: String) -> Int? {
        var infos = stat()
        guard stat(chemin, &infos) == 0, (infos.st_mode & S_IFMT) == S_IFDIR else { return nil }
        return max(0, Int(infos.st_nlink) - 2)
    }
}

/// Décide, d'un relevé à l'autre, si la corbeille vient d'être vidée.
struct SuiviCorbeille {
    private var precedent: Int?

    /// Vrai quand le nombre d'éléments baisse jusqu'à « vide ». Finder laisse souvent un
    /// `.DS_Store` caché : 1 élément restant compte comme vide s'il y en avait au moins 2.
    mutating func observer(elements: Int) -> Bool {
        defer { precedent = elements }
        guard let avant = precedent, elements < avant else { return false }
        return elements == 0 || (elements == 1 && avant >= 2)
    }
}
