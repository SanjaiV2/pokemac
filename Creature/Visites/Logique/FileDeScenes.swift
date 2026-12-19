import Foundation

/// Les visites des créatures amies, une à la fois à l'écran.
enum SceneSociale: Equatable, Sendable {
    /// Un ou plusieurs mots du même ami : une seule visite.
    case mots([Message])
    case tocToc(Ami)
    case nouvelAmi(Ami)

    var ami: Ami {
        switch self {
        case .mots(let mots): mots[0].expediteur
        case .tocToc(let ami), .nouvelAmi(let ami): ami
        }
    }
}

/// Ce qui attend son tour. Un mot n'est jamais perdu ; un toc-toc trop vieux ne veut plus rien dire.
struct FileDeScenes: Sendable {
    private var attente: [(scene: SceneSociale, depuis: TimeInterval)] = []

    var estVide: Bool { attente.isEmpty }

    mutating func ajouter(_ scene: SceneSociale, a t: TimeInterval) {
        // Le même ami qui refait toc-toc pendant qu'on attend : une seule visite.
        if case .tocToc(let ami) = scene,
           attente.contains(where: { if case .tocToc(let autre) = $0.scene { autre.id == ami.id } else { false } }) { return }
        // Il écrit plusieurs mots à la suite : sa créature les apporte tous en une fois.
        if case .mots(let nouveaux) = scene {
            for (rang, deja) in attente.enumerated() {
                guard case .mots(let mots) = deja.scene, deja.scene.ami.id == scene.ami.id else { continue }
                attente[rang].scene = .mots(mots + nouveaux)
                return
            }
        }
        attente.append((scene, t))
    }

    mutating func suivante(a t: TimeInterval) -> SceneSociale? {
        while !attente.isEmpty {
            let (scene, depuis) = attente.removeFirst()
            if case .tocToc = scene, t - depuis > ReglagesVisites.peremptionTocToc { continue }
            return scene
        }
        return nil
    }

    /// « Ne pas déranger », plein écran, veille : plus aucune visite. Rend les mots, à poser sur le Dock sans bruit.
    mutating func vider() -> [Message] {
        defer { attente = [] }
        return attente.flatMap { attendu -> [Message] in if case .mots(let mots) = attendu.scene { mots } else { [] } }
    }
}
