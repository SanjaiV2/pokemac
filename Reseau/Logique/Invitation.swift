// Ce qu'on peut coller dans « le code ou le lien d'un ami » : le code, le lien, ou le message d'invitation en entier.

import Foundation

enum Invitation: Equatable {
    case lien(jeton: String)
    case code(String)

    init?(_ colle: String) {
        let texte = colle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !texte.isEmpty else { return nil }
        if let lien = texte.firstMatch(of: #/pokemac://invitation/([0-9a-fA-F]{32})\b/#) {
            self = .lien(jeton: String(lien.1))
        } else if let code = texte.firstMatch(of: #/\b[A-Z]{3}-[A-Z0-9]{3}\b/#) {
            self = .code(String(code.0))
        } else {
            self = .code(texte)   // tapé à la main, en minuscules ou sans tiret : le serveur s'y retrouve
        }
    }

    /// Le message à envoyer à un ami, prêt à coller dans une conversation.
    static func message(code: String, lien: URL) -> String {
        "Ajoute-moi sur PokéMac ! Mon code : \(code)\nOu ouvre ce lien une fois l'app installée : \(lien.absoluteString)"
    }
}
