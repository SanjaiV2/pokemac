import Foundation

/// Ce que deux créatures en visite font ensemble. Rien n'est dessiné pour elles : on rejoue les poses
/// que chaque espèce a déjà (si l'une manque, `Pose.repli` en prend une proche), avec un petit symbole.
/// Seul le nom (`rawValue`) voyage entre les deux Mac, dans le mot d'animation de l'état.
enum ActiviteCommune: String, CaseIterable, Sendable {
    case coucou, calin, assis, danse, sieste, balle, highfive, cadeau, selfie

    var titre: String {
        switch self {
        case .coucou: "Coucou"
        case .calin: "Câlin"
        case .assis: "S'asseoir ensemble"
        case .danse: "Danser"
        case .sieste: "Sieste"
        case .balle: "Jouer à la balle"
        case .highfive: "High five"
        case .cadeau: "Faire un cadeau"
        case .selfie: "Selfie"
        }
    }

    var emoji: String {
        switch self {
        case .coucou: "👋"
        case .calin: "💞"
        case .assis: "🪑"
        case .danse: "🎶"
        case .sieste: "💤"
        case .balle: "⚽️"
        case .highfive: "🙌"
        case .cadeau: "🎁"
        case .selfie: "📸"
        }
    }

    var duree: TimeInterval {
        switch self {
        case .coucou: 2
        case .calin: 3
        case .assis: 8
        case .danse: 10
        case .sieste: 10
        case .balle: 8
        case .highfive: 2.5
        case .cadeau: 3
        case .selfie: 3
        }
    }

    /// L'invitée va se placer à côté de la créature de la maison.
    var rapproche: Bool {
        switch self {
        case .calin, .highfive, .cadeau, .selfie, .balle: true
        case .coucou, .assis, .danse, .sieste: false
        }
    }

    /// L'autre créature fait la même chose en même temps (sauf le cadeau : l'une donne, l'autre est contente).
    var reciproque: Bool { self != .cadeau }

    var poses: [Pose] {
        switch self {
        case .coucou: [.content, .face]
        case .calin: [.content]
        case .assis: [.assise, .assise2]
        case .danse: [.danse1, .danse2]
        case .sieste: [.dort]
        case .balle: [.joue1, .joue2]
        case .highfive: [.victoire]
        case .cadeau: [.content, .face]
        case .selfie: [.face, .content]
        }
    }

    /// Le mot d'animation reçu de l'ami (« marche » et « repos » n'en sont pas).
    init?(anim: String) { self.init(rawValue: anim) }
}
