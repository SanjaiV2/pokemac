import Foundation

/// Ce qui lie deux amis, compté sur ce Mac seulement : mots, visites, minutes passées ensemble.
/// Le niveau est calculé, jamais envoyé : le serveur n'en sait rien.
struct LienAmi: Codable, Equatable, Sendable {
    var visites = 0
    var minutes = 0
    var mots = 0

    static let seuils = [0, 10, 30, 80, 160, 320]
    static let noms = ["Nouvel ami", "Copain", "Ami", "Bon ami", "Grand ami", "Âme sœur"]

    /// Un mot vaut 2 points, une visite 10, chaque minute ensemble 1.
    var points: Int { mots * 2 + visites * 10 + minutes }
    /// De 0 à 5.
    var niveau: Int { Self.seuils.lastIndex { points >= $0 } ?? 0 }
    var nom: String { Self.noms[niveau] }

    /// Où il en est vers le niveau suivant, de 0 à 1 (1 au dernier niveau).
    var progression: Double {
        guard niveau < Self.seuils.count - 1 else { return 1 }
        let (bas, haut) = (Self.seuils[niveau], Self.seuils[niveau + 1])
        return Double(points - bas) / Double(haut - bas)
    }
}

/// Un mot écrit pour être envoyé plus tard.
struct MotProgramme: Codable, Equatable {
    var mot: BrouillonGarde
    var le: Date
}
