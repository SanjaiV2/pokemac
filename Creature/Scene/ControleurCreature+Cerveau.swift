import AppKit

/// Ce que le cerveau décide, rendu visible : où aller, quoi tenir, comment se tenir, quoi dire.
extension ControleurCreature {
    /// A → B : ce qu'elle fait en ce moment (pour la fiche).
    var etat: EtatCreature {
        switch physique.mode {
        case .enLAir: return physique.vitesse.dy > 0 ? .saute : .tombe
        case .grimpe, .tenue: return .saute
        case .auSol:
            switch cerveau.sommeil {
            case .dort: return .dort
            case .assise, .allongee: return .assise
            case .eveillee: return cerveau.activite == .jouerBalle || comportement.surObjectif ? .joue : .marche
            }
        }
    }

    /// A → B : son humeur du moment.
    var humeur: Humeur { cerveau.humeur }

    /// Assise, allongée, endormie : elle ne marche pas (sauf pour aller dormir sur le Dock après 2 h).
    var doitResterSurPlace: Bool {
        cerveau.sommeil > .eveillee && !(cerveau.nuitTardive && !surLeSol)
    }

    private var surLeSol: Bool {
        if case .sol = physique.support?.genre { return true }
        return false
    }

    /// Quelques fois par seconde : le cerveau réfléchit, et on applique sa décision.
    func penser(t: TimeInterval) {
        if let reaction = cerveau.actualiser(a: t) { jouer(reaction) }

        // Où aller : le Dock pour dormir après 2 h, sinon le haut de la fenêtre active pour son activité.
        if cerveau.nuitTardive {
            comportement.objectif = .sol(ecran: monde.carte.ecran(contenant: physique.position)?.index ?? 0)
        } else if cerveau.activite.surPlace, cerveau.sommeil == .eveillee, !boude, let active = monde.fenetreActive {
            comportement.objectif = .fenetre(id: active.id)
        } else {
            comportement.objectif = nil
        }

        apparence.posture(cerveau.sommeil)
        apparence.palir(cerveau.affalee)
        apparence.accessoire(accessoire)
    }

    /// Le petit objet à côté d'elle (provisoire : un emoji, en attendant les dessins).
    private var accessoire: String? {
        if cerveau.sommeil == .dort { return "💤" }
        if cerveau.sommeil > .eveillee { return nil }
        if cerveau.activite == .jouerBalle { return "⚽️" }
        guard comportement.surObjectif else { return nil }
        switch cerveau.activite {
        case .taperClavier: return posesFrappe == nil ? "⌨️" : nil
        case .regarderPage: return "🔍"
        case .popcorn: return "🍿"
        case .danser: return "🎵"
        case .ecrireLettre: return "✉️"
        case .peindre: return "🎨"
        case .lunettesCrayon: return "✏️"
        case .manette: return "🎮"
        case .chut: return "🤫"
        case .flanerie, .fouiller, .jouerBalle: return nil
        }
    }

    /// Une réaction du cerveau : une bulle, un son, un petit mouvement.
    func jouer(_ reaction: Reaction) {
        switch reaction {
        case .reveilSursaut:
            apparence.sursaut()
            apparence.bulle("!", duree: 0.8)
            Son.pop.jouer()
        case .feteRetour:
            apparence.sursaut()
            apparence.bulle("🎉")
            apparence.envol("✦", nombre: 5, couleur: .systemYellow)
            Son.joie.jouer()
        case .baille, .bailleSoir:
            apparence.bulle("🥱")
        case .essuieFront:
            apparence.bulle("💦")
        case .panique:
            apparence.trembler(duree: 0.8)
            apparence.bulle("🪫")
            Son.cri.jouer()
        case .montrePrise:
            apparence.bulle("🔌", duree: 4)
        case .joieChargeur:
            apparence.sursaut()
            apparence.bulle("⚡️")
            Son.joie.jouer()
        case .cafe:
            apparence.bulle("☕️", duree: 4)
        case .sandwich:
            apparence.bulle("🥪", duree: 4)
        case .bonnetDeNuit:
            apparence.bulle("🌙", duree: 3)
        case .auLit:
            apparence.bulle("🛏️?", duree: 3)
        case .couverture:
            apparence.bulle("🛌", duree: 3)
        case .decue:
            apparence.bulle("😑", duree: 1.5)
        case .tapeVite:
            apparence.bulle("⌨️💨")
        case .cacheTremble:
            apparence.trembler(duree: 1.5)
            apparence.bulle("😨")
        case .panneauChut:
            apparence.bulle("🤫", duree: 3)
        case .micro(let micro):
            jouer(micro)
        }
    }

    private func jouer(_ micro: MicroReaction) {
        switch micro {
        case .telechargement: apparence.bulle("📦")
        case .capture:
            apparence.bulle("📸")
            Son.tink.jouer()
        case .cleUSB: apparence.bulle("💾")
        case .airpods: apparence.bulle("🎧")
        case .themeSombre: apparence.bulle("🕶️")
        case .copierColler: apparence.bulle("📋")
        case .camera: apparence.bulle("👋")
        case .corbeilleVidee: apparence.bulle("🗑️")
        case .reveilSysteme:
            apparence.ecraser(force: 0.5)
            apparence.bulle("🥱")
        }
    }
}
