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
    /// Images intermédiaires : la marche en 4 temps, l'escalade, la chute et la prise animées.
    case marche3, marche4, dos2, tombe2, tenue2
    /// Assise, elle tourne la tête de temps en temps.
    case assise2
    /// Réactions : contente quand on la caresse, sonnée après une grosse chute.
    case content, etourdie
    /// Elle tape au clavier quand on code (le Codeur, lui, a code1 / code2).
    case frappe1, frappe2
    /// Le Touche-à-tout bricole avec sa clé quand il ne fait rien.
    case bricole1, bricole2
    /// Les activités à la façon de chacun : danser, peindre, lire un livre, jouer à la manette.
    case danse1, danse2, peint1, peint2, livre1, livre2, jeu1, jeu2
    /// Assise, elle mange du popcorn dans son seau.
    case mange1, mange2
    /// En réunion, elle écoute avec un casque ; pour les messages et la bureautique, elle écrit sur un carnet.
    case ecoute1, ecoute2, ecrit1, ecrit2
}

extension Pose {
    /// La pose selon l'état. Priorité : tenue > suspendue > en l'air > grimpe > marche > sommeil.
    /// `image` compte les images d'animation (`Reglages.imagesDeMarcheParSeconde` par seconde).
    static func choisir(mode: ModeCorps, enMarche: Bool, sommeil: NiveauSommeil,
                        suspendue: Bool, image: Int) -> Pose {
        let agitee = (image / Reglages.imagesParPoseAgitee) % 2 == 1
        if mode == .tenue { return (image / Reglages.imagesParPoseTenue) % 2 == 1 ? .tenue2 : .tenue }
        if suspendue { return agitee ? .tombe2 : .tombe }
        switch mode {
        case .enLAir: return agitee ? .tombe2 : .tombe
        case .grimpe: return agitee ? .dos2 : .dos
        case .auSol, .tenue: break
        }
        if enMarche { return [Pose.marche1, .marche3, .marche2, .marche4][image % 4] }
        switch sommeil {
        case .dort, .allongee: return .dort
        case .assise:
            let regarde = image % Reglages.imagesCycleAssise >= Reglages.imagesCycleAssise - Reglages.imagesRegardAssise
            return regarde ? .assise2 : .assise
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
        // Sans image intermédiaire, la pose de base reste affichée : l'animation est celle d'avant.
        case .marche4: return Pose.marche2.repli(disponibles: disponibles)
        case .marche3, .dos2, .tombe2, .tenue2, .assise2: return base.repli(disponibles: disponibles)
        default: secours = [.face]
        }
        return secours.first(where: disponibles.contains) ?? Pose.allCases.first(where: disponibles.contains)
    }

    /// Les poses vues de côté, à retourner quand elle va vers la gauche.
    var deProfil: Bool {
        [.profil, .marche1, .marche2, .marche3, .marche4].contains(self)
    }

    /// Les deux images de l'espèce qui tape au clavier (les siennes, sinon celles du Codeur), nil sans dessins.
    static func frappe(disponibles: Set<Pose>) -> [Pose]? {
        if disponibles.isSuperset(of: [.frappe1, .frappe2]) { return [.frappe1, .frappe2] }
        if disponibles.isSuperset(of: [.code1, .code2]) { return [.code1, .code2] }
        return nil
    }

    /// La pose sans son animation : l'image fixe quand les animations sont réduites.
    var base: Pose {
        switch self {
        case .marche2, .marche3, .marche4: .marche1
        case .dos2: .dos
        case .tombe2: .tombe
        case .tenue2: .tenue
        case .assise2: .assise
        case .frappe2: .frappe1
        case .bricole2: .bricole1
        case .danse2: .danse1
        case .peint2: .peint1
        case .livre2: .livre1
        case .jeu2: .jeu1
        case .mange2: .mange1
        case .ecoute2: .ecoute1
        case .ecrit2: .ecrit1
        default: self
        }
    }
}

/// Le contenu de `<Espece>.json`, écrit par l'outil de nettoyage des planches.
/// Clé = `Pose.rawValue`, valeurs = [x, y] en pixels de grille (origine en bas à gauche).
struct InfosPlanche: Codable, Equatable, Sendable {
    var yeux: [String: [[Double]]]
}
