import Foundation

/// PROVISOIRE (la mémoire locale appartient à B) : garde le profil dans les préférences de l'app.
enum StockageProvisoire {
    private static let cle = "profilProvisoire"

    static func charger() -> ProfilCreature? {
        guard let donnees = UserDefaults.standard.data(forKey: cle) else { return nil }
        return try? JSONDecoder().decode(ProfilCreature.self, from: donnees)
    }

    static func enregistrer(_ profil: ProfilCreature) {
        if let donnees = try? JSONEncoder().encode(profil) { UserDefaults.standard.set(donnees, forKey: cle) }
    }

    static func effacer() {
        UserDefaults.standard.removeObject(forKey: cle)
    }
}
