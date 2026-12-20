// Ce que le serveur envoie, tel quel (JSON), et sa traduction vers le Contrat V2.
// Une valeur inconnue (ami avec une version plus récente de l'app) ne fait jamais tout échouer.

import Foundation

struct CreatureEchangee: Codable, Equatable {
    var nom: String
    var espece: String
    var teinte: String
    var brillante: Bool
    var stade: String
    var objets: [String]

    init(_ p: ProfilCreature) {
        nom = p.nom
        espece = p.espece.rawValue
        teinte = p.couleur.teinte.rawValue
        brillante = p.couleur.brillante
        stade = p.stade.rawValue
        objets = p.objetsPortes.map(\.rawValue)
    }

    init(_ c: CreatureAmie) {
        nom = c.nom
        espece = c.espece.rawValue
        teinte = c.couleur.teinte.rawValue
        brillante = c.couleur.brillante
        stade = c.stade.rawValue
        objets = c.objetsPortes.map(\.rawValue)
    }

    var creature: CreatureAmie {
        CreatureAmie(nom: nom, espece: Espece(rawValue: espece) ?? .toucheATout,
                     couleur: Couleur(teinte: Couleur.Teinte(rawValue: teinte) ?? .bleu, brillante: brillante),
                     stade: Stade(rawValue: stade) ?? .bebe, objetsPortes: objets.compactMap(Objet.init(rawValue:)))
    }
}

struct AmiEchange: Codable, Equatable {
    var id: UUID
    var pseudo: String
    var creature: CreatureEchangee
    var statut: String?
    var presence: String
    var vu_le: Double?

    init(_ a: Ami) {
        id = a.id
        pseudo = a.pseudo
        creature = CreatureEchangee(a.creature)
        statut = a.statut
        presence = a.presence.rawValue
        vu_le = a.vuLe?.timeIntervalSince1970
    }

    var ami: Ami {
        let presence = Presence(rawValue: presence) ?? .horsLigne
        // Là en ce moment, l'heure change à chaque battement et ne dit rien : la liste reste la même.
        return Ami(id: id, pseudo: pseudo, creature: creature.creature, presence: presence, statut: statut,
                   vuLe: presence == .horsLigne ? vu_le.map(Date.init(timeIntervalSince1970:)) : nil)
    }
}

struct MessageEchange: Codable, Equatable {
    var id: UUID
    var de: AmiEchange
    var texte: String
    var papier: String
    var emoji: String?
    var envoye_le: Double

    init(_ m: Message) {
        id = m.id
        de = AmiEchange(m.expediteur)
        texte = m.texte
        papier = m.papier.rawValue
        emoji = m.emoji
        envoye_le = m.envoyeLe.timeIntervalSince1970
    }

    var message: Message {
        Message(id: id, expediteur: de.ami, texte: texte, papier: Papier(rawValue: papier) ?? .lettre,
                emoji: emoji, envoyeLe: Date(timeIntervalSince1970: envoye_le))
    }
}

struct DemandeEchange: Codable, Equatable, Identifiable {
    var id: UUID
    var pseudo: String
    var creature: CreatureEchangee
}

struct SignalEchange: Codable, Equatable {
    struct Donnees: Codable, Equatable {
        var message: UUID?
        var reaction: String?
        var stade: String?
        var visite: UUID?
    }
    var id: Int64
    var type: String
    var de: AmiEchange
    var donnees: Donnees
}

struct MonCompte: Codable, Equatable {
    var id: UUID
    var code: String
    var pseudo: String
    var statut: String?
    var fantome: Bool
    var secours: Bool
}

/// La réponse à un signal de vie.
struct Battement: Codable, Equatable {
    var moi: MonCompte
    var amis: [AmiEchange]
    var demandes: [DemandeEchange]
    var messages: [MessageEchange]
    var signaux: [SignalEchange]
}

struct CompteCree: Codable, Equatable {
    var id: UUID
    var code: String
    var pseudo: String
}

/// Ce que le serveur garde pour retrouver sa créature sur un autre Mac (en plus de ce que voient les amis).
struct Sauvegarde: Codable, Equatable {
    var energie: Int
    var calin: Int
    var sociabilite: Int
    var objetsGagnes: [String]
    var joursActifs: Int
    var anniversaire: Double

    init(_ p: ProfilCreature) {
        energie = p.curseurs.energie
        calin = p.curseurs.calin
        sociabilite = p.curseurs.sociabilite
        objetsGagnes = p.objetsGagnes.map(\.rawValue)
        joursActifs = p.joursActifs
        anniversaire = p.anniversaire.timeIntervalSince1970
    }
}

struct CompteRetrouve: Codable, Equatable {
    var id: UUID
    var code: String
    var pseudo: String
    var creature: CreatureEchangee
    var sauvegarde: Sauvegarde?
    var statut: String?

    /// La créature telle qu'elle était ; sans sauvegarde, au moins ce que voyaient les amis.
    func profil(maintenant: Date) -> ProfilCreature {
        let c = creature.creature
        return ProfilCreature(
            espece: c.espece, couleur: c.couleur, nom: c.nom,
            anniversaire: sauvegarde.map { Date(timeIntervalSince1970: $0.anniversaire) } ?? maintenant,
            curseurs: sauvegarde.map { Personnalite(energie: $0.energie, calin: $0.calin, sociabilite: $0.sociabilite) }
                ?? Personnalite(energie: 50, calin: 50, sociabilite: 50),
            objetsGagnes: sauvegarde?.objetsGagnes.compactMap(Objet.init(rawValue:)) ?? c.objetsPortes,
            objetsPortes: c.objetsPortes, stade: c.stade, joursActifs: sauvegarde?.joursActifs ?? 0,
            souvenirs: [Souvenir(date: maintenant, texte: "\(c.nom) a déménagé sur ce Mac.")])
    }
}
