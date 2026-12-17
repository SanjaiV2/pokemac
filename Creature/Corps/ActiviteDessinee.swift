import Foundation

/// Les objets dessinés à côté d'elle pendant une activité (`Objet-<nom>.png`) ; un emoji si le dessin manque.
enum ObjetActivite: String, CaseIterable, Sendable {
    case loupe, popcorn, musique, lettre, palette, crayon, manette, casque, clavier

    var emoji: String {
        switch self {
        case .loupe: "🔍"
        case .popcorn: "🍿"
        case .musique: "🎵"
        case .lettre: "✉️"
        case .palette: "🎨"
        case .crayon: "✏️"
        case .manette: "🎮"
        case .casque: "🎧"
        case .clavier: "⌨️"
        }
    }
}

/// Ce que montre une activité de fond, selon les dessins de l'espèce : ses propres poses quand elle en a
/// (chacune tape, lit ou joue à sa façon), et un objet à côté d'elle.
struct ActiviteDessinee: Equatable, Sendable {
    var poses: [Pose]?
    var imagesParPose = Reglages.imagesParPoseActivite
    var objet: ObjetActivite?

    /// nil : rien de particulier (elle flâne, fouille ou joue à la balle).
    static func pour(_ activite: ActiviteFond, disponibles: Set<Pose>) -> ActiviteDessinee? {
        let frappe = Pose.frappe(disponibles: disponibles)
        func paire(_ a: Pose, _ b: Pose) -> [Pose]? { disponibles.isSuperset(of: [a, b]) ? [a, b] : nil }
        switch activite {
        case .taperClavier:
            return ActiviteDessinee(poses: frappe, imagesParPose: Reglages.imagesParFrappe, objet: frappe == nil ? .clavier : nil)
        case .ecrireLettre:
            return ActiviteDessinee(poses: frappe, imagesParPose: Reglages.imagesParFrappe, objet: .lettre)
        case .lunettesCrayon:
            return ActiviteDessinee(poses: frappe, imagesParPose: Reglages.imagesParFrappe, objet: .crayon)
        case .regarderPage:
            let lit = paire(.lit1, .lit2)
            return ActiviteDessinee(poses: lit, objet: lit == nil ? .loupe : nil)
        case .manette:
            let joue = paire(.joue1, .joue2)
            return ActiviteDessinee(poses: joue, objet: joue == nil ? .manette : nil)
        case .popcorn:
            return ActiviteDessinee(poses: disponibles.contains(.assise) ? [.assise] : nil, objet: .popcorn)
        case .danser: return ActiviteDessinee(objet: .musique)
        case .peindre: return ActiviteDessinee(objet: .palette)
        case .chut: return ActiviteDessinee(objet: .casque)
        case .flanerie, .fouiller, .jouerBalle: return nil
        }
    }

    /// La pose à montrer à cette image d'animation (`Reglages.imagesDeMarcheParSeconde` par seconde).
    func pose(image: Int) -> Pose? {
        guard let poses, !poses.isEmpty else { return nil }
        return poses[(image / max(imagesParPose, 1)) % poses.count]
    }
}

/// Le petit objet à côté d'elle : un dessin d'activité ou un emoji (💤, ⚽️).
enum Accessoire: Equatable, Sendable {
    case emoji(String)
    case objet(ObjetActivite)
}
