import CoreGraphics
import Foundation

// La physique de la créature : marcher, sauter, tomber, être embarquée, grimper.
// Swift pur (testable sans écran). La position est le milieu du bas de la créature,
// en coordonnées globales (celles de la carte du monde).

enum ModeCorps: Equatable, Sendable {
    /// Debout ou en marche sur une plateforme.
    case auSol
    /// Saut, chute ou lancer.
    case enLAir
    /// Escalade le côté d'une fenêtre jusqu'à son bord du haut.
    case grimpe(xMur: CGFloat, yCible: CGFloat, cible: Plateforme.Genre)
    /// Au bout du curseur.
    case tenue
}

enum EvenementCorps: Equatable, Sendable {
    case quitteLeSol
    case atterri(hauteurChute: CGFloat)
    case boutDePlateforme
    case embarquee
    case lachePrise
    case rebond
}

struct MoteurPhysique: Sendable {
    private(set) var position: CGPoint
    private(set) var vitesse = CGVector.zero
    private(set) var mode = ModeCorps.enLAir
    /// La plateforme sous ses pieds (au sol seulement).
    private(set) var support: Plateforme?
    /// 1 = vers la droite, -1 = vers la gauche.
    var direction: CGFloat = 1
    var enMarche = false
    /// Multiplie la vitesse de marche (fatigue, course…).
    var facteurVitesse: CGFloat = 1
    /// Le phénix plane : près du sol, il freine jusqu'à cette vitesse de chute (nil = chute libre).
    var vitesseMaxChute: CGFloat?
    /// Vrai tant qu'il plane (en descendant, à moins de `hauteurPlane` de ce qu'il y a sous lui).
    private(set) var plane = false
    /// Temps passé hors de tous les écrans.
    private(set) var horsEcranDepuis: TimeInterval = 0
    /// Temps passé en l'air ou à grimper sans se poser.
    private(set) var sansAppuiDepuis: TimeInterval = 0

    private var hauteurMax: CGFloat = 0
    private var secousse: TimeInterval = 0

    init(position: CGPoint) {
        self.position = position
        self.hauteurMax = position.y
    }

    var estAuSol: Bool { mode == .auSol }

    // MARK: - Ordres

    /// Saute en arc de parabole vers un point (le bas de la créature y arrivera).
    mutating func sauter(vers cible: CGPoint) {
        let g = Reglages.gravite
        let dx = cible.x - position.x
        let dy = cible.y - position.y
        let hauteur = max(dy, 0) + Reglages.margeHauteurSaut
        let vy = (2 * g * hauteur).squareRoot()
        let duree = (vy + max(vy * vy - 2 * g * dy, 0).squareRoot()) / g
        vitesse = CGVector(dx: dx / duree, dy: vy)
        if dx != 0 { direction = dx > 0 ? 1 : -1 }
        decoller()
    }

    /// Escalade le côté d'une fenêtre (x du mur) jusqu'à son bord du haut.
    mutating func grimper(vers cible: Plateforme, xMur: CGFloat) {
        position.x = xMur
        mode = .grimpe(xMur: xMur, yCible: cible.y, cible: cible.genre)
        support = nil
        vitesse = .zero
    }

    /// Posée à un endroit précis, hors physique (coin secret). Il faut ensuite `tomber` ou `teleporter`.
    mutating func percher(a point: CGPoint) {
        position = point
        vitesse = .zero
        support = nil
        enMarche = false
    }

    mutating func tomber(vitesseInitiale: CGVector = .zero) {
        vitesse = vitesseInitiale
        decoller()
    }

    mutating func attraper() {
        mode = .tenue
        support = nil
        enMarche = false
        vitesse = .zero
        plane = false
    }

    /// Pendant qu'on la tient : elle suit le point donné.
    mutating func suivre(_ point: CGPoint) {
        position = point
        hauteurMax = point.y
    }

    /// Relâchée avec la vitesse de la souris.
    mutating func lancer(vitesse: CGVector) {
        self.vitesse = vitesse
        decoller()
    }

    mutating func teleporter(sur plateforme: Plateforme, x: CGFloat) {
        position = CGPoint(x: x, y: plateforme.y)
        poser(sur: plateforme)
        horsEcranDepuis = 0
    }

    // MARK: - Une image

    mutating func avancer(dt: TimeInterval, carte: CarteMonde) -> [EvenementCorps] {
        var evenements: [EvenementCorps] = []
        switch mode {
        case .auSol: avancerAuSol(dt: dt, carte: carte, evenements: &evenements)
        case .enLAir: avancerEnLAir(dt: dt, carte: carte, evenements: &evenements)
        case let .grimpe(xMur, yCible, cible): avancerGrimpe(dt: dt, carte: carte, xMur: xMur, yCible: yCible, cible: cible, evenements: &evenements)
        case .tenue: break
        }
        let dansUnEcran = carte.ecran(contenant: CGPoint(x: position.x, y: position.y + 1)) != nil
        horsEcranDepuis = dansUnEcran ? 0 : horsEcranDepuis + dt
        sansAppuiDepuis = (mode == .auSol || mode == .tenue) ? 0 : sansAppuiDepuis + dt
        return evenements
    }

    private mutating func avancerAuSol(dt: TimeInterval, carte: CarteMonde, evenements: inout [EvenementCorps]) {
        guard let ancien = support else {
            decoller(); evenements.append(.quitteLeSol); return
        }

        // Sa fenêtre a bougé : elle est embarquée avec.
        if let id = ancien.fenetreID {
            guard let fenetre = carte.fenetre(id: id), let coin = ancien.coinFenetre else {
                decoller(); evenements.append(.quitteLeSol); return
            }
            let deplacement = CGVector(dx: fenetre.cadre.minX - coin.x, dy: fenetre.cadre.maxY - coin.y)
            if deplacement != .zero {
                position.x += deplacement.dx
                position.y += deplacement.dy
                evenements.append(.embarquee)
                let vitesseFenetre = (deplacement.dx * deplacement.dx + deplacement.dy * deplacement.dy).squareRoot() / max(dt, 1 / 120)
                secousse = vitesseFenetre > Reglages.vitesseSecousse ? secousse + dt : max(0, secousse - dt)
                if secousse > Reglages.dureeAgrippee {
                    secousse = 0
                    tomber(vitesseInitiale: CGVector(dx: deplacement.dx / dt * 0.3, dy: 0))
                    evenements.append(.lachePrise)
                    return
                }
            } else {
                secousse = max(0, secousse - dt)
            }
        }

        if enMarche {
            position.x += direction * Reglages.vitesseMarche * facteurVitesse * dt
        }

        if let morceau = carte.plateforme(genre: ancien.genre, x: position.x) {
            poser(sur: morceau)
            return
        }

        // Une plateforme voisine à la même hauteur (fenêtre collée, écran voisin) : elle continue.
        if let voisine = carte.plateformes.first(where: { $0.contient(x: position.x) && abs($0.y - position.y) < 2 }) {
            poser(sur: voisine)
            return
        }

        // Toujours une partie de sa plateforme ? Alors elle est au bout : elle s'arrête au bord.
        if let reste = carte.plateformes.filter({ $0.genre == ancien.genre }).min(by: {
            $0.distanceHorizontale(x: position.x) < $1.distanceHorizontale(x: position.x)
        }), reste.distanceHorizontale(x: position.x) <= Reglages.vitesseMarche * facteurVitesse * dt + 1 {
            position.x = min(max(position.x, reste.xMin), reste.xMax)
            poser(sur: reste)
            evenements.append(.boutDePlateforme)
            return
        }

        // Le morceau sous elle a disparu (fenêtre fermée, recouverte, minimisée…).
        decoller()
        evenements.append(.quitteLeSol)
    }

    private mutating func avancerEnLAir(dt: TimeInterval, carte: CarteMonde, evenements: inout [EvenementCorps]) {
        let ancienne = position
        vitesse.dy -= Reglages.gravite * dt
        plane = false
        if let maximum = vitesseMaxChute, vitesse.dy < 0,
           let dessous = carte.plateformes.filter({ $0.contient(x: ancienne.x) && $0.y <= ancienne.y }).map(\.y).max(),
           ancienne.y - dessous <= Reglages.hauteurPlane {
            // Ailes ouvertes : il freine en douceur vers sa vitesse de planeur.
            if vitesse.dy < -maximum {
                vitesse.dy += (-maximum - vitesse.dy) * min(1, Reglages.freinagePlane * dt)
            }
            plane = true
        }
        var nouvelle = CGPoint(x: position.x + vitesse.dx * dt, y: position.y + vitesse.dy * dt)

        // Rebonds sur les bords de l'écran (sauf là où un autre écran continue).
        let ecran = carte.ecran(contenant: ancienne) ?? carte.ecranLePlusProche(de: ancienne)
        if let ecran {
            let demi = Reglages.tailleCreature / 2
            let cadre = ecran.cadre
            if nouvelle.x - demi < cadre.minX, carte.ecran(contenant: CGPoint(x: cadre.minX - 1, y: nouvelle.y)) == nil {
                nouvelle.x = cadre.minX + demi
                vitesse.dx = abs(vitesse.dx) * Reglages.rebond
                evenements.append(.rebond)
            } else if nouvelle.x + demi > cadre.maxX, carte.ecran(contenant: CGPoint(x: cadre.maxX + 1, y: nouvelle.y)) == nil {
                nouvelle.x = cadre.maxX - demi
                vitesse.dx = -abs(vitesse.dx) * Reglages.rebond
                evenements.append(.rebond)
            }
            if nouvelle.y + Reglages.tailleCreature > cadre.maxY, vitesse.dy > 0 {
                nouvelle.y = cadre.maxY - Reglages.tailleCreature
                vitesse.dy = -abs(vitesse.dy) * Reglages.rebond
                evenements.append(.rebond)
            }
        }

        position = nouvelle
        hauteurMax = max(hauteurMax, position.y)
        if plane {
            // Freiné, il arrive comme s'il tombait de la hauteur qui donne sa vitesse (v² / 2g).
            hauteurMax = min(hauteurMax, position.y + vitesse.dy * vitesse.dy / (2 * Reglages.gravite))
        }
        guard vitesse.dy <= 0 else { return }

        // Atterrissage : on ne se pose qu'en descendant, en traversant le bord d'une plateforme.
        if let cible = carte.plateformes
            .filter({ $0.contient(x: nouvelle.x) && ancienne.y >= $0.y - 0.5 && nouvelle.y <= $0.y })
            .max(by: { $0.y < $1.y }) {
            position.y = cible.y
            atterrir(sur: cible, evenements: &evenements)
            return
        }

        // Filet de sécurité : jamais plus bas que le sol de l'écran.
        if let ecran, nouvelle.y < ecran.hauteurSol, let sol = carte.sol(ecran: ecran.index) {
            position = CGPoint(x: min(max(nouvelle.x, sol.xMin), sol.xMax), y: sol.y)
            atterrir(sur: sol, evenements: &evenements)
        }
    }

    private mutating func avancerGrimpe(dt: TimeInterval, carte: CarteMonde, xMur: CGFloat, yCible: CGFloat,
                                        cible: Plateforme.Genre, evenements: inout [EvenementCorps]) {
        let morceaux = carte.plateformes.filter { $0.genre == cible }
        guard let arrivee = morceaux.min(by: { $0.distanceHorizontale(x: xMur) < $1.distanceHorizontale(x: xMur) }) else {
            decoller(); evenements.append(.quitteLeSol); return
        }
        position.x = xMur
        position.y += Reglages.vitesseGrimpe * dt
        if position.y >= arrivee.y {
            let marge = min(Reglages.tailleCreature / 2, arrivee.largeur / 2)
            position = CGPoint(x: min(max(xMur, arrivee.xMin + marge), arrivee.xMax - marge), y: arrivee.y)
            poser(sur: arrivee)
            evenements.append(.atterri(hauteurChute: 0))
        }
    }

    // MARK: - Outils

    private mutating func decoller() {
        mode = .enLAir
        support = nil
        hauteurMax = position.y
    }

    private mutating func poser(sur plateforme: Plateforme) {
        mode = .auSol
        support = plateforme
        position.y = plateforme.y
        vitesse = .zero
        plane = false
    }

    private mutating func atterrir(sur plateforme: Plateforme, evenements: inout [EvenementCorps]) {
        let hauteur = hauteurMax - plateforme.y
        poser(sur: plateforme)
        hauteurMax = plateforme.y
        evenements.append(.atterri(hauteurChute: max(hauteur, 0)))
    }
}
