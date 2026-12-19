// Stades et objets (tâche B5), en logique pure : la mémoire lui donne les journées vécues
// et le profil, elle rend le stade atteint, les objets mérités et ce que la créature porte.
// Tous les chiffres sont dans `Commun/Reglages.swift`, section `ReglagesEvolution`.

import Foundation

/// Ce que la progression a besoin de savoir d'une journée (depuis la naissance).
struct JourVecu: Equatable {
    var jour: Date                       // minuit, heure locale
    var actif: Bool                      // jour actif (30 min de Mac éveillé)
    var secondesNuit: TimeInterval = 0   // usage réel après minuit
    var secondesMatinTot: TimeInterval = 0  // usage réel avant 7 h
    var secondesMusique: TimeInterval = 0   // app de musique au premier plan
}

/// Ce que les objets demandent en plus des journées vécues.
struct FaitsVecus: Equatable {
    var joursActifs = 0
    var aEuUnAmi = false
    var motsRecus = 0
    var aujourdhui = Date()
}

enum Progression {
    // MARK: Stades

    /// Le stade atteint avec ce nombre de jours actifs. Elle ne régresse jamais.
    static func stade(joursActifs: Int, actuel: Stade) -> Stade {
        let atteint = Stade.allCases.last { s in
            s == .bebe || (ReglagesEvolution.joursActifsParStade[s].map { joursActifs >= $0 } ?? false)
        } ?? .bebe
        return rang(atteint) > rang(actuel) ? atteint : actuel
    }

    static func rang(_ s: Stade) -> Int { Stade.allCases.firstIndex(of: s) ?? 0 }

    // MARK: Objets gagnés

    /// Les objets mérités d'après les journées vécues (dans l'ordre du Contrat).
    static func objetsMerites(_ jours: [JourVecu], faits: FaitsVecus = FaitsVecus(joursActifs: 0, aujourdhui: .distantPast),
                              calendrier: Calendar) -> [Objet] {
        let r = ReglagesEvolution.self
        let nuits = jours.filter { $0.secondesNuit >= r.usageMinPlage }.count
        let matins = jours.filter { $0.secondesMatinTot >= r.usageMinPlage }.count
        let serie = plusLongueSerie(jours.filter(\.actif).map(\.jour), calendrier: calendrier)
        return Objet.allCases.filter { objet in
            switch objet {
            case .bonnetDeNuit: nuits >= r.nuitsPourBonnet
            case .lunettesDeSoleil: matins >= r.matinsPourLunettes
            case .echarpe: serie >= r.joursDAffileePourEcharpe
            case .badgeAmi: faits.aEuUnAmi
            case .ballon: faits.motsRecus >= r.motsPourBallon
            case .casqueAudio: jours.reduce(0) { $0 + $1.secondesMusique } >= r.musiquePourCasque
            case .couronne: faits.joursActifs >= r.joursPourCouronne
            case .plante: faits.joursActifs >= r.joursPourPlante
            case .bonnetDeNoel, .citrouille: enSaison(objet, le: faits.aujourdhui, calendrier: calendrier)
            }
        }
    }

    /// Les objets de saison se gagnent quelques jours par an (et restent gagnés ensuite).
    static func enSaison(_ objet: Objet, le date: Date, calendrier: Calendar) -> Bool {
        guard let saison = ReglagesEvolution.saisons[objet] else { return false }
        let c = calendrier.dateComponents([.month, .day], from: date)
        return c.month == saison.mois && saison.jours.contains(c.day ?? 0)
    }

    /// Le plus grand nombre de jours qui se suivent dans la liste.
    static func plusLongueSerie(_ jours: [Date], calendrier: Calendar) -> Int {
        let tries = Set(jours.map { calendrier.startOfDay(for: $0) }).sorted()
        var meilleure = 0, courante = 0
        var precedent: Date?
        for jour in tries {
            if let precedent, calendrier.date(byAdding: .day, value: 1, to: precedent) == jour {
                courante += 1
            } else {
                courante = 1
            }
            meilleure = max(meilleure, courante)
            precedent = jour
        }
        return meilleure
    }

    // MARK: Objets portés

    static func estDeTete(_ objet: Objet) -> Bool { ReglagesEvolution.objetsDeTete.contains(objet) }

    /// Vrai si cette tenue respecte la règle : objets gagnés, 1 de tête au plus, accessoires selon le stade.
    static func tenueValide(_ portes: [Objet], gagnes: [Objet], stade: Stade) -> Bool {
        let tete = portes.filter(estDeTete).count
        let accessoires = portes.count - tete
        return Set(portes).count == portes.count
            && portes.allSatisfy(gagnes.contains)
            && tete <= ReglagesEvolution.objetsDeTeteMax
            && accessoires <= (ReglagesEvolution.accessoiresMax[stade] ?? 1)
    }

    /// Met l'objet si la tenue le permet, sans rien enlever. Sert quand un objet vient d'être gagné :
    /// elle l'enfile tout de suite si la place est libre.
    static func enfilerSiPlaceLibre(_ objet: Objet, dans p: inout ProfilCreature) {
        let essai = p.objetsPortes + [objet]
        if !p.objetsPortes.contains(objet), tenueValide(essai, gagnes: p.objetsGagnes, stade: p.stade) {
            p.objetsPortes = essai
        }
    }

    /// Met l'objet en retirant, si besoin, celui qui occupe la même place (le plus ancien d'abord).
    /// Rend false si l'objet n'est pas gagné.
    static func porter(_ objet: Objet, dans p: inout ProfilCreature) -> Bool {
        guard p.objetsGagnes.contains(objet) else { return false }
        guard !p.objetsPortes.contains(objet) else { return true }
        var portes = p.objetsPortes + [objet]
        while !tenueValide(portes, gagnes: p.objetsGagnes, stade: p.stade),
              let i = portes.firstIndex(where: { $0 != objet && estDeTete($0) == estDeTete(objet) }) {
            portes.remove(at: i)
        }
        guard tenueValide(portes, gagnes: p.objetsGagnes, stade: p.stade) else { return false }
        p.objetsPortes = portes
        return true
    }

    // MARK: Textes des souvenirs

    static func nom(_ stade: Stade) -> String {
        switch stade {
        case .bebe: "Bébé"
        case .jeune: "Jeune"
        case .adulte: "Adulte"
        case .ancienne: "Ancienne"
        }
    }

    static func nom(_ objet: Objet) -> String {
        switch objet {
        case .bonnetDeNuit: "un bonnet de nuit"
        case .lunettesDeSoleil: "des lunettes de soleil"
        case .echarpe: "une écharpe"
        case .badgeAmi: "un badge d'ami"
        case .ballon: "un ballon"
        case .casqueAudio: "un casque audio"
        case .couronne: "une couronne"
        case .plante: "une plante en pot"
        case .bonnetDeNoel: "un bonnet de Noël"
        case .citrouille: "une citrouille"
        }
    }
}
