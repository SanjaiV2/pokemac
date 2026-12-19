import Foundation

// Le cerveau : reçoit les événements du Contrat (B) et les interactions (gestes), et choisit
// une humeur, une activité de fond, un niveau de sommeil et parfois une réaction ponctuelle.
// Swift pur, sans écran : testé par CerveauTests. Le temps est passé en paramètre (secondes).
//
// Règle d'or n° 3 : les réactions venues du système sont rares (une réaction forte toutes les
// 5 minutes au plus, plus un temps de repos par type). Les interactions, elles, ont toujours
// une réponse immédiate (règle n° 7), gérée par les gestes.

struct Cerveau: Sendable {
    private(set) var humeur = Humeur.normale
    private(set) var activite = ActiviteFond.flanerie
    private(set) var sommeil = NiveauSommeil.eveillee
    private(set) var niveauBatterie = 100
    private(set) var branche = true
    private(set) var creneau: Creneau?
    private(set) var nePasDeranger = false
    /// Plein écran ou réunion : elle est cachée, aucune réaction.
    /// Deux raisons séparées : sortir de l'une ne la montre pas si l'autre dure encore.
    private(set) var cacheePleinEcran = false
    private(set) var cacheeReunion = false
    var cachee: Bool { cacheePleinEcran || cacheeReunion }
    /// Après 2 h du matin : elle dort sur le Dock et se rendort si on la réveille.
    var nuitTardive: Bool { creneau == .tardNuit }
    /// Batterie sous 10 % : affalée et pâle.
    var affalee: Bool { !branche && niveauBatterie < Reglages.batterieAffalee }

    private var categorie = CategorieApp.inconnue
    private var categorieDemandee: CategorieApp?
    private var dernierChangementActivite: TimeInterval = -.infinity
    private var debutConcentration: TimeInterval?
    private var derniereInteraction: TimeInterval
    private var derniereCaresse: TimeInterval = -.infinity
    private var boudeJusqua: TimeInterval = -.infinity
    private var excitationJusqua: TimeInterval = -.infinity
    private var derniereReactionForte: TimeInterval = -.infinity
    private var reposParType: [String: TimeInterval] = [:]
    private var dernierAuLit: TimeInterval = -.infinity
    private var lancers: [TimeInterval] = []

    init(maintenant: TimeInterval) {
        derniereInteraction = maintenant
    }

    func boude(a t: TimeInterval) -> Bool { t < boudeJusqua }

    /// Multiplie la vitesse de marche selon l'humeur et la batterie.
    var facteurVitesse: Double {
        if !branche && niveauBatterie < Reglages.batterieFatiguee { return Reglages.facteurVitesseFatiguee }
        switch humeur {
        case .fatiguee: return Reglages.facteurVitesseFatiguee
        case .excitee: return Reglages.facteurVitesseExcitee
        default: return 1
        }
    }

    // MARK: - Événements du système (B)

    mutating func recevoir(_ evenement: EvenementSysteme, a t: TimeInterval) -> Reaction? {
        defer { actualiserHumeur(a: t) }
        switch evenement {
        case .appActive(let nouvelle):
            categorieDemandee = nouvelle
            actualiserActivite(a: t)
            return nil

        case let .batterie(niveau, estBranche):
            return changerBatterie(niveau: niveau, branche: estBranche, a: t)

        case .creneauHoraire(let nouveau):
            guard nouveau != creneau else { return nil }
            creneau = nouveau
            if nouveau == .tardNuit { sommeil = .dort }
            return reactionForte(reactionDuCreneau(nouveau), type: "creneau", repos: 0, a: t)

        case .inactivite(let secondes):
            let niveau: NiveauSommeil = secondes >= 600 ? .dort : secondes >= 300 ? .allongee : secondes >= 120 ? .assise : .eveillee
            guard niveau > sommeil else { return nil }
            sommeil = niveau
            return niveau == .allongee ? .baille : nil

        case .retourUtilisateur(let longue):
            let dormait = sommeil > .eveillee
            if !nuitTardive { sommeil = .eveillee }
            derniereInteraction = t
            if longue {
                excitationJusqua = t + Reglages.dureeExcitation
                return .feteRetour
            }
            return dormait && !nuitTardive ? .reveilSursaut : nil

        case .veille, .verrouillage, .deverrouillage:
            return nil

        case .reveil:
            return reactionForte(.micro(.reveilSysteme), type: "reveil", repos: 0, a: t, toujours: true)

        case .pleinEcran(let actif):
            cacheePleinEcran = actif
            return nil

        case .reunion(let actif):
            cacheeReunion = actif
            return nil

        case .nePasDeranger(let actif):
            nePasDeranger = actif
            return actif ? .panneauChut : nil

        case .microReaction(let micro):
            return reactionForte(.micro(micro), type: micro.rawValue, repos: Self.repos(de: micro), a: t)

        case .frappeRapide:
            return reactionForte(.tapeVite, type: "frappeRapide", repos: 300, a: t)

        case .rageClavier:
            return reactionForte(.cacheTremble, type: "rageClavier", repos: 600, a: t)
        }
    }

    /// Un ami arrive, un mot est livré : elle est toute contente pendant un moment.
    mutating func exciter(a t: TimeInterval) {
        excitationJusqua = t + Reglages.dureeExcitation
        actualiserHumeur(a: t)
    }

    /// Réglages de B : famille « heure » coupée, ou plus aucun créneau à la nouvelle heure de coucher.
    /// Elle oublie le créneau en cours (sinon « au lit ? » continuerait toute la journée).
    mutating func oublierCreneau() {
        creneau = nil
    }

    // MARK: - Interactions (gestes)

    /// Renvoie une réaction qui remplace la réponse normale au geste (ex. panique si batterie très faible).
    mutating func interaction(_ geste: Interaction, a t: TimeInterval) -> Reaction? {
        defer { actualiserHumeur(a: t) }
        derniereInteraction = t
        switch geste {
        case .clic:
            if nuitTardive { return .decue }
            if affalee { return .panique }
            if sommeil > .eveillee { sommeil = .eveillee }
            return nil
        case .clicsRapides:
            boudeJusqua = t + Reglages.dureeBoude
        case .caresse:
            derniereCaresse = t
            boudeJusqua = -.infinity
        case .lancer:
            lancers.append(t)
            lancers.removeAll { t - $0 > 60 }
            if lancers.count >= Reglages.lancersAvantBouderie { boudeJusqua = t + Reglages.dureeBoude }
        case .lancersRepetes, .attrape:
            if !nuitTardive { sommeil = .eveillee }
        }
        return nil
    }

    // MARK: - À chaque image (ou presque)

    /// Applique l'activité en attente et recalcule l'humeur. Renvoie parfois une réaction (« au lit ? »).
    mutating func actualiser(a t: TimeInterval) -> Reaction? {
        actualiserActivite(a: t)
        actualiserHumeur(a: t)
        if creneau == .nuit, !cachee, sommeil < .dort, t - dernierAuLit >= Reglages.intervalleAuLit {
            dernierAuLit = t
            return .auLit
        }
        return nil
    }

    // MARK: - Règles

    /// Elle change d'activité au plus une fois toutes les 20 s (pour ne pas clignoter).
    private mutating func actualiserActivite(a t: TimeInterval) {
        if let demandee = categorieDemandee, t - dernierChangementActivite >= Reglages.delaiChangementActivite {
            categorieDemandee = nil
            if demandee != categorie || dernierChangementActivite == -.infinity {
                categorie = demandee
                dernierChangementActivite = t
                let concentree: Set<CategorieApp> = [.code, .crea, .bureautique]
                if concentree.contains(demandee) {
                    if debutConcentration == nil { debutConcentration = t }
                } else {
                    debutConcentration = nil
                }
            }
        }
        activite = humeur == .ennuyee && sommeil == .eveillee ? .jouerBalle : ActiviteFond(categorie: categorie)
    }

    /// Une seule humeur à la fois, choisie par priorité.
    private mutating func actualiserHumeur(a t: TimeInterval) {
        let tard = creneau == .nuit || creneau == .tardNuit
        if (!branche && niveauBatterie < Reglages.batterieFatiguee) || tard {
            humeur = .fatiguee
        } else if t < excitationJusqua {
            humeur = .excitee
        } else if t < boudeJusqua {
            humeur = .boudeuse
        } else if t - derniereCaresse < Reglages.dureeContente {
            humeur = .contente
        } else if let debut = debutConcentration, t - debut >= Reglages.delaiConcentration {
            humeur = .concentree
        } else if t - derniereInteraction >= Reglages.delaiEnnui, sommeil == .eveillee {
            humeur = .ennuyee
        } else {
            humeur = .normale
        }
        if humeur == .ennuyee, sommeil == .eveillee { activite = .jouerBalle }
        else if activite == .jouerBalle { activite = ActiviteFond(categorie: categorie) }
    }

    private mutating func changerBatterie(niveau: Int, branche estBranche: Bool, a t: TimeInterval) -> Reaction? {
        let ancienNiveau = niveauBatterie
        let etaitBranche = branche
        niveauBatterie = niveau
        branche = estBranche
        if estBranche {
            // Chargeur qu'on vient de brancher : elle se relève d'un coup et saute de joie.
            return etaitBranche ? nil : .joieChargeur
        }
        // Seuils franchis vers le bas seulement.
        if niveau < Reglages.batteriePrise, ancienNiveau >= Reglages.batteriePrise || etaitBranche {
            return .montrePrise
        }
        if niveau < Reglages.batterieAffalee, ancienNiveau >= Reglages.batterieAffalee || etaitBranche {
            return nil  // elle s'affale (état visible), la panique vient quand on clique
        }
        if niveau < Reglages.batterieFatiguee, ancienNiveau >= Reglages.batterieFatiguee || etaitBranche {
            return reactionForte(.essuieFront, type: "batterie", repos: 0, a: t)
        }
        return nil
    }

    private func reactionDuCreneau(_ creneau: Creneau) -> Reaction {
        switch creneau {
        case .matin: .cafe
        case .midi: .sandwich
        case .soir: .bailleSoir
        case .nuit: .bonnetDeNuit
        case .tardNuit: .couverture
        }
    }

    /// Une réaction venue du système : refusée si elle est cachée, en « Ne pas déranger »,
    /// endormie, si une réaction forte a eu lieu il y a moins de 5 min, ou si ce type est en repos.
    private mutating func reactionForte(_ reaction: Reaction, type: String, repos: TimeInterval,
                                        a t: TimeInterval, toujours: Bool = false) -> Reaction? {
        guard !cachee else { return nil }
        if !toujours {
            guard !nePasDeranger, sommeil < .dort || reaction == .couverture,
                  t - derniereReactionForte >= Reglages.reposReactionForte,
                  t >= reposParType[type] ?? -.infinity
            else { return nil }
        }
        derniereReactionForte = t
        reposParType[type] = t + repos
        return reaction
    }

    /// Temps de repos de chaque micro-réaction (cahier des charges).
    static func repos(de micro: MicroReaction) -> TimeInterval {
        switch micro {
        case .telechargement: 120
        case .capture: 60
        case .cleUSB: 300
        case .airpods, .camera, .corbeilleVidee: 600
        case .copierColler: 180
        case .themeSombre, .reveilSysteme: 0
        }
    }
}
