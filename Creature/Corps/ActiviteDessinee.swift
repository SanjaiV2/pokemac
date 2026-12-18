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
            if let ecrit = paire(.ecrit1, .ecrit2) { return ActiviteDessinee(poses: ecrit) }
            return ActiviteDessinee(poses: frappe, imagesParPose: Reglages.imagesParFrappe, objet: .lettre)
        case .lunettesCrayon:
            if let ecrit = paire(.ecrit1, .ecrit2) { return ActiviteDessinee(poses: ecrit) }
            return ActiviteDessinee(poses: frappe, imagesParPose: Reglages.imagesParFrappe, objet: .crayon)
        case .regarderPage:
            return ActiviteDessinee(poses: paire(.lit1, .lit2) ?? paire(.livre1, .livre2), sinon: .loupe)
        case .manette:
            return ActiviteDessinee(poses: paire(.joue1, .joue2) ?? paire(.jeu1, .jeu2), sinon: .manette)
        case .popcorn:
            if let mange = paire(.mange1, .mange2) { return ActiviteDessinee(poses: mange) }
            return ActiviteDessinee(poses: disponibles.contains(.assise) ? [.assise] : nil, objet: .popcorn)
        case .danser: return ActiviteDessinee(poses: paire(.danse1, .danse2), sinon: .musique)
        case .peindre: return ActiviteDessinee(poses: paire(.peint1, .peint2), sinon: .palette)
        case .chut: return ActiviteDessinee(poses: paire(.ecoute1, .ecoute2), sinon: .casque)
        case .flanerie, .fouiller, .jouerBalle: return nil
        }
    }

    /// Ses propres poses quand elle en a, sinon l'objet de l'activité à côté d'elle.
    init(poses: [Pose]?, sinon objet: ObjetActivite) {
        self.init(poses: poses, objet: poses == nil ? objet : nil)
    }

    init(poses: [Pose]? = nil, imagesParPose: Int = Reglages.imagesParPoseActivite, objet: ObjetActivite? = nil) {
        self.poses = poses
        self.imagesParPose = imagesParPose
        self.objet = objet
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
