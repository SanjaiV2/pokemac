// Ce que le cerveau décide : une activité de fond, un niveau de sommeil, et parfois une réaction.

/// Ce qu'elle fait près de la fenêtre active, selon la catégorie de l'app.
enum ActiviteFond: String, Equatable, Sendable {
    case flanerie
    case taperClavier       // code
    case regarderPage       // navigation
    case popcorn            // vidéo
    case danser             // musique (110 BPM, on ne lit pas le son)
    case ecrireLettre       // messages
    case peindre            // créa
    case lunettesCrayon     // bureautique
    case manette            // jeu
    case chut               // réunion
    case fouiller           // Finder / Réglages
    case jouerBalle         // humeur ennuyée : elle joue seule (jamais un reproche)

    init(categorie: CategorieApp) {
        switch categorie {
        case .code: self = .taperClavier
        case .navigation: self = .regarderPage
        case .video: self = .popcorn
        case .musique: self = .danser
        case .messages: self = .ecrireLettre
        case .crea: self = .peindre
        case .bureautique: self = .lunettesCrayon
        case .jeu: self = .manette
        case .reunion: self = .chut
        case .finderReglages: self = .fouiller
        case .inconnue: self = .flanerie
        }
    }

    /// Les activités qui se font sur place, au bord de la fenêtre active.
    var surPlace: Bool { self != .flanerie && self != .fouiller }
}

/// Inactivité de l'utilisateur : 2 min assise, 5 min allongée, 10 min endormie.
enum NiveauSommeil: Int, Comparable, Sendable {
    case eveillee, assise, allongee, dort

    static func < (a: NiveauSommeil, b: NiveauSommeil) -> Bool { a.rawValue < b.rawValue }
}

/// Une réaction ponctuelle (rare, sauf quand on interagit avec elle).
enum Reaction: Equatable, Sendable {
    // Retour de l'utilisateur
    case reveilSursaut, feteRetour, baille
    // Batterie
    case essuieFront, panique, montrePrise, joieChargeur
    // Heure de la journée
    case cafe, sandwich, bailleSoir, bonnetDeNuit, auLit, couverture, decue
    // Micro-réactions
    case micro(MicroReaction)
    case tapeVite, cacheTremble, panneauChut
}

/// Ce que l'utilisateur fait directement à la créature (vient des gestes).
enum Interaction: Equatable, Sendable {
    case clic, clicsRapides, caresse, attrape, lancer, lancersRepetes
}
