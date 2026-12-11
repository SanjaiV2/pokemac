// Temps de repos des micro-réactions (règle d'or 3 : elle est rare, donc précieuse).
// Une micro-réaction d'un type donné n'est transmise qu'une fois par période de repos.

import Foundation

struct ReposMicroReactions {
    private let durees: [MicroReaction: TimeInterval]
    private var dernieres: [MicroReaction: Date] = [:]

    init(durees: [MicroReaction: TimeInterval] = ReglagesCapteurs.reposMicroReactions) {
        self.durees = durees
    }

    /// Vrai si la micro-réaction peut partir maintenant (et démarre alors son repos).
    mutating func autoriser(_ type: MicroReaction, maintenant: Date) -> Bool {
        if let derniere = dernieres[type], let repos = durees[type],
           maintenant.timeIntervalSince(derniere) < repos {
            return false
        }
        dernieres[type] = maintenant
        return true
    }
}
