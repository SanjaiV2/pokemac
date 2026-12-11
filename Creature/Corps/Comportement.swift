import CoreGraphics
import Foundation

// Le comportement de déplacement : quand marcher, s'arrêter, faire demi-tour, sauter,
// grimper, se téléporter. Swift pur ; le hasard est injecté pour pouvoir tester.

/// Ce que le corps signale à l'apparence et aux sons.
enum SignalCorps: Equatable, Sendable {
    case saute
    case grimpe
    case cri
    case atterrissage(hauteur: CGFloat)
    case etourdie
    case finEtourdie
    case embarquee
    case teleportee(depart: CGPoint)
}

struct Comportement: Sendable {
    var hasard: Hasard
    /// Quand c'est vrai (assise, endormie, boude…), elle ne marche pas.
    var immobile = false
    /// Un x à rejoindre sur la plateforme actuelle (s'écarter, rejoindre une fenêtre…).
    var destinationX: CGFloat?
    /// Une plateforme à rejoindre pour y faire son activité (le haut de la fenêtre active).
    /// Elle y va en marchant et en sautant ; coincée trop longtemps, elle s'y téléporte.
    var objectif: Plateforme.Genre? {
        didSet { if objectif != oldValue { versObjectifDepuis = 0 } }
    }
    /// Vrai quand elle est arrivée sur son objectif et s'y est arrêtée.
    private(set) var surObjectif = false
    private var versObjectifDepuis: TimeInterval = 0
    private(set) var etourdieReste: TimeInterval = 0
    private var pauseReste: TimeInterval = 0
    private var prochainSautAuHasard: TimeInterval

    init(hasard: Hasard = Hasard()) {
        var hasard = hasard
        prochainSautAuHasard = hasard.entre(Reglages.sautAuHasardMin, Reglages.sautAuHasardMax)
        self.hasard = hasard
    }

    var estEtourdie: Bool { etourdieReste > 0 }

    /// Étourdie (chute haute, tournis après des lancers) : elle ne bouge plus pendant ce temps.
    mutating func etourdir(duree: TimeInterval) {
        etourdieReste = max(etourdieReste, duree)
    }

    /// Bond sur place vers un point (attraper le curseur).
    mutating func bondir(vers point: CGPoint, physique: inout MoteurPhysique) -> Bool {
        guard physique.estAuSol, !estEtourdie else { return false }
        physique.sauter(vers: point)
        return true
    }

    mutating func decider(dt: TimeInterval, physique: inout MoteurPhysique, carte: CarteMonde,
                          evenements: [EvenementCorps]) -> [SignalCorps] {
        var signaux: [SignalCorps] = []
        var auBout = false
        for evenement in evenements {
            switch evenement {
            case .quitteLeSol, .lachePrise:
                signaux.append(.cri)
            case .atterri(let hauteur) where hauteur > Reglages.hauteurEtourdie:
                etourdieReste = Reglages.dureeEtourdie
                signaux.append(.etourdie)
            case .atterri(let hauteur):
                signaux.append(.atterrissage(hauteur: hauteur))
            case .embarquee:
                signaux.append(.embarquee)
            case .boutDePlateforme:
                auBout = true
            case .rebond:
                break
            }
        }

        // Coincée ou hors écran trop longtemps : petit nuage de fumée, retour sur le Dock.
        if physique.mode != .tenue,
           physique.horsEcranDepuis >= Reglages.delaiTeleportation || physique.sansAppuiDepuis >= Reglages.delaiTeleportation,
           let sol = carte.sol(ecran: 0), let ecran = carte.ecrans.first {
            let depart = physique.position
            let x = ecran.cadre.midX + hasard.entre(-150, 150)
            physique.teleporter(sur: sol, x: x)
            signaux.append(.teleportee(depart: depart))
            return signaux
        }

        if etourdieReste > 0 {
            etourdieReste -= dt
            physique.enMarche = false
            if etourdieReste <= 0 { signaux.append(.finEtourdie) }
            return signaux
        }

        surObjectif = false
        guard physique.estAuSol, let support = physique.support else { return signaux }

        if let cible = destinationX {
            allerVers(cible, physique: &physique, auBout: auBout)
            return signaux
        }

        if immobile {
            physique.enMarche = false
            // Jamais assise sur les boutons rouge, jaune, vert : elle se pousse d'abord.
            if support.estDansZoneInterdite(x: physique.position.x), let fin = support.finZoneInterdite {
                physique.direction = 1
                physique.enMarche = physique.position.x < min(fin + Reglages.tailleCreature / 2, support.xMax)
            }
            return signaux
        }

        if let objectif, let cible = carte.plateformes.filter({ $0.genre == objectif && $0.largeur >= Reglages.tailleCreature })
            .max(by: { $0.largeur < $1.largeur }) {
            rejoindre(cible, dt: dt, physique: &physique, carte: carte, support: support, auBout: auBout, signaux: &signaux)
            return signaux
        }

        flaner(dt: dt, physique: &physique, carte: carte, support: support, auBout: auBout, signaux: &signaux)
        return signaux
    }

    // MARK: - Rejoindre l'objectif

    private mutating func rejoindre(_ cible: Plateforme, dt: TimeInterval, physique: inout MoteurPhysique, carte: CarteMonde,
                                    support: Plateforme, auBout: Bool, signaux: inout [SignalCorps]) {
        let position = physique.position
        let place = pointDArrivee(sur: cible, depuis: CGPoint(x: (cible.xMin + cible.xMax) / 2, y: cible.y), direction: 0)

        if support.genre == cible.genre {
            versObjectifDepuis = 0
            // Arrivée : elle sort de la zone des boutons, puis s'installe.
            if support.estDansZoneInterdite(x: position.x), let fin = support.finZoneInterdite {
                physique.direction = 1
                physique.enMarche = position.x < min(fin + Reglages.tailleCreature / 2, support.xMax)
                return
            }
            physique.enMarche = false
            surObjectif = true
            return
        }

        versObjectifDepuis += dt
        if versObjectifDepuis >= Reglages.delaiAvantTeleportObjectif {
            versObjectifDepuis = 0
            physique.teleporter(sur: cible, x: place.x)
            signaux.append(.teleportee(depart: position))
            return
        }

        // À portée : elle saute dessus.
        let atteignables = carte.plateformesAtteignables(depuis: position, portee: Reglages.porteeSaut, sauf: support)
        if atteignables.contains(cible) {
            sauter(vers: cible, physique: &physique, carte: carte, signaux: &signaux)
            return
        }
        // Sinon elle marche vers elle, et au bout saute sur ce qui l'en rapproche.
        physique.enMarche = true
        physique.direction = place.x >= position.x ? 1 : -1
        if auBout {
            let distance = { (p: Plateforme) in abs(p.y - cible.y) + p.distanceHorizontale(x: place.x) }
            let actuelle = distance(support)
            if let etape = atteignables.filter({ distance($0) < actuelle }).min(by: { distance($0) < distance($1) }) {
                sauter(vers: etape, physique: &physique, carte: carte, signaux: &signaux)
            } else {
                physique.enMarche = false
            }
        }
    }

    // MARK: - Flânerie

    private mutating func flaner(dt: TimeInterval, physique: inout MoteurPhysique, carte: CarteMonde,
                                 support: Plateforme, auBout: Bool, signaux: inout [SignalCorps]) {
        if pauseReste > 0 {
            pauseReste -= dt
            physique.enMarche = false
            return
        }
        physique.enMarche = true

        if auBout {
            if !(hasard.chance(Reglages.chanceSautAuBout) && sauterQuelquePart(physique: &physique, carte: carte, versLAvant: true, signaux: &signaux)) {
                physique.direction *= -1
            }
            return
        }

        prochainSautAuHasard -= dt
        if prochainSautAuHasard <= 0 {
            prochainSautAuHasard = hasard.entre(Reglages.sautAuHasardMin, Reglages.sautAuHasardMax)
            if sauterQuelquePart(physique: &physique, carte: carte, versLAvant: false, signaux: &signaux) { return }
        }

        if hasard.chance(Reglages.chanceDemiTourParSeconde * dt) {
            physique.direction *= -1
        } else if hasard.chance(Reglages.chancePauseParSeconde * dt), !support.estDansZoneInterdite(x: physique.position.x) {
            pauseReste = hasard.entre(Reglages.pauseMin, Reglages.pauseMax)
        }
    }

    /// Saute (ou, rarement, grimpe) vers une plateforme à portée. Renvoie faux s'il n'y en a pas.
    mutating func sauterQuelquePart(physique: inout MoteurPhysique, carte: CarteMonde, versLAvant: Bool,
                                    signaux: inout [SignalCorps]) -> Bool {
        let position = physique.position
        let direction = physique.direction
        let candidates = carte.plateformesAtteignables(depuis: position, portee: Reglages.porteeSaut, sauf: physique.support)
            .filter { !versLAvant || (pointDArrivee(sur: $0, depuis: position, direction: direction).x - position.x) * direction >= 0 }
        guard let cible = candidates.randomElement(using: &hasard) else { return false }
        sauter(vers: cible, physique: &physique, carte: carte, signaux: &signaux)
        return true
    }

    mutating func sauter(vers cible: Plateforme, physique: inout MoteurPhysique, carte: CarteMonde,
                         signaux: inout [SignalCorps]) {
        let position = physique.position
        if cible.y > position.y + 20, let id = cible.fenetreID, let fenetre = carte.fenetre(id: id),
           hasard.chance(Reglages.chanceGrimper) {
            let demi = Reglages.tailleCreature / 2
            let aGauche = abs(position.x - fenetre.cadre.minX) <= abs(position.x - fenetre.cadre.maxX)
            physique.grimper(vers: cible, xMur: aGauche ? fenetre.cadre.minX - demi + 6 : fenetre.cadre.maxX + demi - 6)
            signaux.append(.grimpe)
            return
        }
        physique.sauter(vers: pointDArrivee(sur: cible, depuis: position, direction: physique.direction))
        signaux.append(.saute)
    }

    /// Où se poser sur une plateforme : le point le plus proche, un peu à l'intérieur,
    /// en évitant la zone des boutons de la fenêtre.
    func pointDArrivee(sur plateforme: Plateforme, depuis position: CGPoint, direction: CGFloat) -> CGPoint {
        let marge = min(Reglages.tailleCreature / 2, plateforme.largeur / 2)
        var minimum = plateforme.xMin + marge
        if let fin = plateforme.finZoneInterdite, fin + marge < plateforme.xMax - marge {
            minimum = max(minimum, fin + marge)
        }
        let souhaite = position.x + direction * Reglages.tailleCreature
        return CGPoint(x: min(max(souhaite, minimum), plateforme.xMax - marge), y: plateforme.y)
    }

    // MARK: - Aller vers un x

    private mutating func allerVers(_ cible: CGFloat, physique: inout MoteurPhysique, auBout: Bool) {
        let ecart = cible - physique.position.x
        if abs(ecart) < 4 || auBout {
            destinationX = nil
            physique.enMarche = false
            return
        }
        physique.direction = ecart > 0 ? 1 : -1
        physique.enMarche = true
    }
}
