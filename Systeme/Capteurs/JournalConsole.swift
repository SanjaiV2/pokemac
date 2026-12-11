// Affiche les événements des capteurs dans la console, pour tester sans la créature de A.
// Tout reste sur le Mac (règle d'or 4) : la console n'est qu'un affichage local.

import Foundation

enum JournalConsole {
    private static let format: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()

    static func afficher(_ evenement: EvenementSysteme) {
        // « PokeMac.CategorieApp.code » → « code » pour une console lisible.
        let texte = "\(evenement)".replacingOccurrences(of: #"PokeMac\.\w+\."#, with: "", options: .regularExpression)
        print("[Capteurs \(format.string(from: Date()))] \(texte)")
    }
}
