import Foundation

/// PROVISOIRE (la mémoire locale appartient à B) : garde l'essentiel du profil dans les préférences
/// de l'app, en attendant le stockage de B. Les curseurs, objets et souvenirs repartent à zéro.
enum StockageProvisoire {
    private static let cle = "profilProvisoire"

    /// Ce qu'on garde (le `ProfilCreature` du Contrat n'est pas `Codable`).
    struct Sauvegarde: Codable, Equatable {
        var espece: String
        var nom: String
        var teinte: String
        var brillante: Bool
        var anniversaire: Date

        init(_ profil: ProfilCreature) {
            espece = profil.espece.rawValue
            nom = profil.nom
            teinte = profil.couleur.teinte.rawValue
            brillante = profil.couleur.brillante
            anniversaire = profil.anniversaire
        }

        var profil: ProfilCreature? {
            guard let espece = Espece(rawValue: espece), let teinte = Couleur.Teinte(rawValue: teinte) else { return nil }
            return Naissance.profil(espece: espece, nom: nom, teinte: teinte, brillante: brillante, le: anniversaire)
        }
    }

    static func charger() -> ProfilCreature? {
        guard let donnees = UserDefaults.standard.data(forKey: cle) else { return nil }
        return (try? JSONDecoder().decode(Sauvegarde.self, from: donnees))?.profil
    }

    static func enregistrer(_ profil: ProfilCreature) {
        if let donnees = try? JSONEncoder().encode(Sauvegarde(profil)) { UserDefaults.standard.set(donnees, forKey: cle) }
    }

    static func effacer() {
        UserDefaults.standard.removeObject(forKey: cle)
    }
}
