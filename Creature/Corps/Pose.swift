import Foundation

/// Les images dessinées de la créature (une par attitude).
enum Pose: String, CaseIterable, Sendable {
    case face, profil, dos, marche1, marche2, assise, dort, tombe, tenue
    /// Le Lecteur : deux doigts sur le front avant de se téléporter, puis il rattrape ses lunettes.
    case teleporte, rattrape
    /// La gameuse ramasse sa manette.
    case ramasse
    /// Animations d'attente : le Codeur tape, le Rêveur s'étire et bâille, le Lecteur lit, la gameuse joue et gagne.
    case code1, code2, baille1, baille2, lit1, lit2, joue1, joue2, victoire
    /// Le Bavard chante, bec ouvert (en alternance avec sa pose de face).
    case chante
    /// Le phénix plane, ailes ouvertes, puis se pose en les déployant.
    case plane, atterrit
}

extension Pose {
    /// La pose selon l'état. Priorité : tenue > suspendue > en l'air > grimpe > marche > sommeil.
    /// `pas` compte les changements de pas (pair = marche1, impair = marche2).
    static func choisir(mode: ModeCorps, enMarche: Bool, sommeil: NiveauSommeil,
                        suspendue: Bool, pas: Int) -> Pose {
        if mode == .tenue { return .tenue }
        if suspendue { return .tombe }
        switch mode {
        case .enLAir: return .tombe
        case .grimpe: return .dos
        case .auSol, .tenue: break
        }
        if enMarche { return pas % 2 == 0 ? .marche1 : .marche2 }
        switch sommeil {
        case .dort, .allongee: return .dort
        case .assise: return .assise
        case .eveillee: return .face
        }
    }

    /// La pose à montrer quand celle-ci n'a pas d'image ; nil si aucune image du tout.
    func repli(disponibles: Set<Pose>) -> Pose? {
        if disponibles.contains(self) { return self }
        let secours: [Pose]
        switch self {
        case .marche2: secours = [.marche1, .profil, .face]
        case .marche1: secours = [.profil, .face]
        case .plane: secours = [.tombe, .face]
        default: secours = [.face]
        }
        return secours.first(where: disponibles.contains) ?? Pose.allCases.first(where: disponibles.contains)
    }

    /// Les poses vues de côté, à retourner quand elle va vers la gauche.
    var deProfil: Bool {
        self == .profil || self == .marche1 || self == .marche2
    }
}

/// Le contenu de `<Espece>.json`, écrit par l'outil de nettoyage des planches.
/// Clé = `Pose.rawValue`, valeurs = [x, y] en pixels de grille (origine en bas à gauche).
struct InfosPlanche: Codable, Equatable, Sendable {
    var yeux: [String: [[Double]]]
}
