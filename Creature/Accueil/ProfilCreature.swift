import Foundation

// Ce que l'écran d'accueil ajoute aux types du Contrat (Espece, Couleur, ProfilCreature appartiennent à B) :
// textes et symboles des espèces, couleurs des teintes, prénoms, tirage « brillante ».

extension Espece {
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

extension Couleur.Teinte {
    /// Rouge, vert, bleu entre 0 et 1 (provisoire, en attendant la palette des dessins).
    var rvb: (Double, Double, Double) {
        switch self {
        case .rouge: (0.93, 0.30, 0.30)
        case .orange: (1.00, 0.58, 0.20)
        case .jaune: (0.97, 0.80, 0.25)
        case .vert: (0.40, 0.78, 0.38)
        case .bleu: (0.30, 0.56, 0.96)
        case .violet: (0.62, 0.45, 0.90)
        case .rose: (0.98, 0.55, 0.72)
        case .gris: (0.62, 0.64, 0.68)
        }
    }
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

    /// Le profil d'une créature qui vient de naître (curseurs au milieu, aucun objet, bébé).
    static func profil(espece: Espece, nom: String, teinte: Couleur.Teinte, brillante: Bool, le date: Date) -> ProfilCreature {
        ProfilCreature(espece: espece, couleur: Couleur(teinte: teinte, brillante: brillante), nom: nom,
                       anniversaire: date, curseurs: Personnalite(energie: 50, calin: 50, sociabilite: 50),
                       objetsGagnes: [], objetsPortes: [], stade: .bebe, joursActifs: 0, souvenirs: [])
    }
}
