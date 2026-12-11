import Foundation

// PROVISOIRE (le modèle appartient à B) : ce que l'écran d'accueil choisit — espèce, nom,
// couleur, brillante ou non, date d'anniversaire. À remplacer par le modèle de B (SwiftData).

enum Espece: String, CaseIterable, Codable, Sendable {
    case codeur, reveur, gamer, lecteur, bavard, toucheATout

    var nom: String {
        switch self {
        case .codeur: "Codeur"
        case .reveur: "Rêveur"
        case .gamer: "Gamer"
        case .lecteur: "Lecteur"
        case .bavard: "Bavard"
        case .toucheATout: "Touche-à-tout"
        }
    }

    var description: String {
        switch self {
        case .codeur: "Adore les claviers qui cliquettent."
        case .reveur: "Toujours la tête dans les nuages."
        case .gamer: "Partant pour jouer, tout le temps."
        case .lecteur: "Curieux de tout, le nez dans les pages."
        case .bavard: "Ne s'arrête jamais de papoter."
        case .toucheATout: "Un peu de tout, beaucoup d'envies."
        }
    }

    /// Symbole provisoire en attendant les dessins.
    var symbole: String {
        switch self {
        case .codeur: "⌨️"
        case .reveur: "☁️"
        case .gamer: "🎮"
        case .lecteur: "📖"
        case .bavard: "💬"
        case .toucheATout: "🧩"
        }
    }
}

/// Les 8 teintes proposées.
enum Teinte: Int, CaseIterable, Codable, Sendable {
    case orange, rouge, rose, violet, bleu, turquoise, vert, jaune

    /// Rouge, vert, bleu entre 0 et 1.
    var rvb: (Double, Double, Double) {
        switch self {
        case .orange: (1.00, 0.58, 0.20)
        case .rouge: (0.93, 0.30, 0.30)
        case .rose: (0.98, 0.55, 0.72)
        case .violet: (0.62, 0.45, 0.90)
        case .bleu: (0.30, 0.56, 0.96)
        case .turquoise: (0.25, 0.78, 0.78)
        case .vert: (0.40, 0.78, 0.38)
        case .jaune: (0.97, 0.80, 0.25)
        }
    }
}

struct ProfilCreature: Codable, Equatable, Sendable {
    var espece: Espece
    var nom: String
    var teinte: Teinte
    /// 1 chance sur 50 : une version « brillante », tirée une seule fois à la naissance.
    var brillante: Bool
    /// L'anniversaire = la date du premier lancement.
    var anniversaire: Date
}

enum Naissance {
    static let prenoms = [
        "Pépin", "Noisette", "Biscotte", "Pistache", "Gribouille", "Câpre", "Moka", "Plume",
        "Tofu", "Praline", "Choupette", "Patate", "Bulle", "Grelot", "Cornichon", "Myrtille",
        "Pixel", "Sésame", "Croquette", "Mochi", "Galet", "Paprika", "Brioche", "Clafoutis",
    ]

    /// Trois prénoms différents au hasard.
    static func suggestions<G: RandomNumberGenerator>(nombre: Int = 3, hasard: inout G) -> [String] {
        Array(prenoms.shuffled(using: &hasard).prefix(nombre))
    }

    static func tirerBrillante(hasard: inout Hasard) -> Bool {
        hasard.chance(Reglages.chanceBrillante)
    }

    /// Le nom tapé, nettoyé ; vide = refusé.
    static func nomValide(_ texte: String) -> String? {
        let nom = texte.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !nom.isEmpty else { return nil }
        return String(nom.prefix(Reglages.longueurMaxNom))
    }
}
