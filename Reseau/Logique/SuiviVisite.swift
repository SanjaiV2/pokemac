// Transforme ce que le serveur dit d'une visite en événements pour la créature, une fois chacun.
// Swift pur : testé sans réseau.

import Foundation

/// La visite telle que le serveur la raconte (`etat_visite`, `repondre_visite`, `ma_visite`).
struct VueVisiteEchange: Codable, Equatable {
    struct Autre: Codable, Equatable {
        var x: Double
        var sens: Int
        var anim: String
        var age: Double?
    }
    var id: UUID
    var role: String
    var etat: String
    var raison: String?
    var ami: AmiEchange
    var autre: Autre?

    var visite: Visite { Visite(id: id, ami: ami.ami, role: RoleVisite(rawValue: role) ?? .visiteur) }
    var finie: Bool { etat == "finie" }
    var fin: FinVisite {
        switch raison {
        case "refusee": .refusee
        case "expiree": .expiree
        case "hors_ligne": .horsLigne
        case "inactive": .inactive
        default: .rentre
        }
    }
}

struct SuiviVisite {
    private var courante: Visite?
    private var commencee = false
    private var dernierEtat: EtatVisite?
    private var finies: Set<UUID> = []

    /// Une visite est demandée ou en cours : on a besoin de ses nouvelles.
    var active: Bool { courante != nil }
    var identifiant: UUID? { courante?.id }
    var enCours: Bool { courante != nil && commencee }

    /// Une visite qu'on vient de créer ou d'accepter : on la suit, sans événement.
    mutating func suivre(_ visite: Visite) {
        guard !finies.contains(visite.id) else { return }
        courante = visite
        commencee = false
        dernierEtat = nil
    }

    mutating func lire(_ vue: VueVisiteEchange) -> [EvenementSocial] {
        let visite = vue.visite
        if vue.finie {
            guard finies.insert(visite.id).inserted else { return [] }
            if courante?.id == visite.id { courante = nil; commencee = false; dernierEtat = nil }
            return [.visiteFinie(visite, vue.fin)]
        }
        guard !finies.contains(visite.id) else { return [] }
        if courante?.id != visite.id { suivre(visite) }
        var evenements: [EvenementSocial] = []
        if vue.etat == "en_cours", !commencee {
            commencee = true
            courante = visite
            evenements.append(.visiteCommence(visite))
        }
        if commencee, let autre = vue.autre {
            let etat = EtatVisite(x: autre.x, sens: autre.sens, anim: autre.anim)
            if etat != dernierEtat {
                dernierEtat = etat
                evenements.append(.etatVisite(etat))
            }
        }
        return evenements
    }

    /// La visite s'arrête de notre côté (on rentre, ou le réseau est perdu).
    mutating func terminer(_ fin: FinVisite) -> [EvenementSocial] {
        guard let visite = courante else { return [] }
        finies.insert(visite.id)
        courante = nil
        commencee = false
        dernierEtat = nil
        return [.visiteFinie(visite, fin)]
    }
}
