// L'adresse du serveur et sa clé publique, lues dans `Serveur.json` (rempli par Serveur/mettre-en-ligne.sh).
// Cette clé est faite pour être dans l'app : elle ne donne accès qu'aux fonctions du serveur, qui
// vérifient tout. La clé « service_role », elle, n'a rien à faire ici ni sur GitHub.

import Foundation

struct ConfigurationServeur: Codable, Equatable {
    var adresse: String
    var cle: String

    /// nil tant que le serveur n'est pas en ligne : l'app marche alors en solo, comme en V1.
    static func lire(_ donnees: Data?) -> (url: URL, cle: String)? {
        guard let donnees, let c = try? JSONDecoder().decode(ConfigurationServeur.self, from: donnees),
              !c.cle.isEmpty, let url = URL(string: c.adresse), url.scheme != nil else { return nil }
        return (url, c.cle)
    }

    static var actuelle: (url: URL, cle: String)? {
        #if DEBUG
        // Essais avec Serveur/local/demarrer.sh : POKEMAC_SERVEUR=http://localhost:54321
        if let local = ProcessInfo.processInfo.environment["POKEMAC_SERVEUR"], let url = URL(string: local) {
            return (url, "local")
        }
        #endif
        return lire(Bundle.main.url(forResource: "Serveur", withExtension: "json").flatMap { try? Data(contentsOf: $0) })
    }
}
