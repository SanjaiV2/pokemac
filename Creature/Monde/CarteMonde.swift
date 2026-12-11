import CoreGraphics
import Foundation

// La carte du monde vue par la créature : le sol, les plateformes (bords du haut
// des fenêtres), les écrans. Swift pur, sans AppKit : testable sans écran.
// Toutes les coordonnées sont globales, façon Cocoa : origine en bas à gauche
// de l'écran principal, y vers le haut.

struct FenetreMonde: Equatable, Sendable {
    let id: Int
    let pid: Int32
    let cadre: CGRect
}

struct EcranMonde: Equatable, Sendable {
    let index: Int
    let cadre: CGRect
    /// Zone sans le Dock ni la barre de menu.
    let zoneUtile: CGRect
    /// Rectangle de l'encoche de la caméra, s'il y en a une.
    let encoche: CGRect?

    /// Le sol : le haut du Dock s'il est en bas, sinon le bas de l'écran.
    var hauteurSol: CGFloat { zoneUtile.minY }
    /// Le plafond : le bas de la barre de menu.
    var basBarreMenu: CGFloat { zoneUtile.maxY }
}

struct Plateforme: Equatable, Sendable {
    enum Genre: Equatable, Sendable {
        case sol(ecran: Int)
        case fenetre(id: Int)
    }

    let genre: Genre
    let y: CGFloat
    let xMin: CGFloat
    let xMax: CGFloat
    /// Coin haut-gauche de la fenêtre, pour suivre ses déplacements (nil pour le sol).
    let coinFenetre: CGPoint?
    /// Fin de la zone interdite (boutons rouge, jaune, vert) si elle touche ce morceau.
    let finZoneInterdite: CGFloat?

    var fenetreID: Int? {
        if case .fenetre(let id) = genre { return id }
        return nil
    }

    var largeur: CGFloat { xMax - xMin }

    func contient(x: CGFloat, marge: CGFloat = 0) -> Bool {
        x >= xMin - marge && x <= xMax + marge
    }

    func estDansZoneInterdite(x: CGFloat) -> Bool {
        guard let fin = finZoneInterdite else { return false }
        return x < fin
    }

    /// Distance horizontale entre un x et ce morceau de plateforme (0 si au-dessus).
    func distanceHorizontale(x: CGFloat) -> CGFloat {
        if x < xMin { return xMin - x }
        if x > xMax { return x - xMax }
        return 0
    }
}

struct CarteMonde: Sendable {
    let ecrans: [EcranMonde]
    /// Fenêtres visibles, de la plus en avant à la plus en arrière.
    let fenetres: [FenetreMonde]
    let plateformes: [Plateforme]

    static let vide = CarteMonde(ecrans: [], fenetres: [])

    init(ecrans: [EcranMonde], fenetres: [FenetreMonde]) {
        self.ecrans = ecrans
        self.fenetres = fenetres
        self.plateformes = Self.solsDe(ecrans) + Self.plateformesDe(fenetres, ecrans: ecrans)
    }

    // MARK: - Recherche

    func ecran(contenant point: CGPoint) -> EcranMonde? {
        ecrans.first { $0.cadre.contains(point) }
    }

    /// L'écran le plus proche d'un point (utile quand la créature sort de l'écran).
    func ecranLePlusProche(de point: CGPoint) -> EcranMonde? {
        ecrans.min { distance($0.cadre, point) < distance($1.cadre, point) }
    }

    func fenetre(id: Int) -> FenetreMonde? {
        fenetres.first { $0.id == id }
    }

    func sol(ecran index: Int) -> Plateforme? {
        plateformes.first { $0.genre == .sol(ecran: index) }
    }

    /// Le morceau de plateforme du même genre (même fenêtre ou même sol) sous ce x.
    func plateforme(genre: Plateforme.Genre, x: CGFloat, marge: CGFloat = 0) -> Plateforme? {
        plateformes.first { $0.genre == genre && $0.contient(x: x, marge: marge) }
    }

    /// La plateforme la plus haute sous un point (pour une chute).
    func plateformeSous(x: CGFloat, y: CGFloat) -> Plateforme? {
        plateformes
            .filter { $0.contient(x: x) && $0.y <= y }
            .max { $0.y < $1.y }
    }

    /// Les plateformes qu'on peut atteindre d'un saut depuis un point.
    func plateformesAtteignables(depuis point: CGPoint, portee: CGFloat, sauf actuelle: Plateforme?) -> [Plateforme] {
        plateformes.filter { p in
            p != actuelle
                && abs(p.y - point.y) <= portee
                && abs(p.y - point.y) > 4
                && p.distanceHorizontale(x: point.x) <= portee
                && p.largeur >= Reglages.largeurMinPlateforme
        }
    }

    // MARK: - Construction

    private static func solsDe(_ ecrans: [EcranMonde]) -> [Plateforme] {
        ecrans.map { ecran in
            Plateforme(
                genre: .sol(ecran: ecran.index),
                y: ecran.hauteurSol,
                xMin: ecran.cadre.minX,
                xMax: ecran.cadre.maxX,
                coinFenetre: nil,
                finZoneInterdite: nil
            )
        }
    }

    private static func plateformesDe(_ fenetres: [FenetreMonde], ecrans: [EcranMonde]) -> [Plateforme] {
        var resultat: [Plateforme] = []
        for (rang, fenetre) in fenetres.enumerated() {
            let haut = fenetre.cadre.maxY
            // Les fenêtres devant celle-ci qui recouvrent son bord du haut.
            let caches = fenetres[..<rang]
                .filter { $0.cadre.minY <= haut && $0.cadre.maxY > haut }
                .map { ($0.cadre.minX, $0.cadre.maxX) }

            for ecran in ecrans where haut > ecran.hauteurSol && haut <= ecran.cadre.maxY {
                let debut = max(fenetre.cadre.minX, ecran.cadre.minX)
                let fin = min(fenetre.cadre.maxX, ecran.cadre.maxX)
                guard fin > debut else { continue }

                let finInterdite = fenetre.cadre.minX + Reglages.zoneInterditeBoutons
                for (xMin, xMax) in soustraire(caches, de: (debut, fin))
                where xMax - xMin >= Reglages.largeurMinPlateforme {
                    resultat.append(Plateforme(
                        genre: .fenetre(id: fenetre.id),
                        y: haut,
                        xMin: xMin,
                        xMax: xMax,
                        coinFenetre: CGPoint(x: fenetre.cadre.minX, y: haut),
                        finZoneInterdite: xMin < finInterdite ? finInterdite : nil
                    ))
                }
            }
        }
        return resultat
    }

    /// Retire des intervalles [a, b] d'un segment : renvoie les morceaux qui restent.
    static func soustraire(_ trous: [(CGFloat, CGFloat)], de segment: (CGFloat, CGFloat)) -> [(CGFloat, CGFloat)] {
        var morceaux = [segment]
        for (a, b) in trous {
            morceaux = morceaux.flatMap { (debut, fin) -> [(CGFloat, CGFloat)] in
                if b <= debut || a >= fin { return [(debut, fin)] }
                var restes: [(CGFloat, CGFloat)] = []
                if a > debut { restes.append((debut, a)) }
                if b < fin { restes.append((b, fin)) }
                return restes
            }
        }
        return morceaux
    }

    private func distance(_ rect: CGRect, _ point: CGPoint) -> CGFloat {
        let dx = max(rect.minX - point.x, 0, point.x - rect.maxX)
        let dy = max(rect.minY - point.y, 0, point.y - rect.maxY)
        return (dx * dx + dy * dy).squareRoot()
    }
}

// MARK: - Zone de jeu

extension CarteMonde {
    /// Où poser la fenêtre « zone de jeu » pour que ces pieds soient dedans (centrés, au tiers bas).
    /// La zone garde toujours un morceau sur l'écran le plus proche : une fenêtre entièrement
    /// hors des écrans ne reçoit plus d'images (CADisplayLink), et la créature resterait figée
    /// dehors sans jamais déclencher la téléportation de secours (ex. : emportée par le glissement
    /// d'un espace plein écran quand on revient au Bureau).
    static func origineZone(pieds point: CGPoint, taille: CGSize, ecrans: [CGRect]) -> CGPoint {
        var origine = CGPoint(x: (point.x - taille.width / 2).rounded(),
                              y: (point.y - taille.height / 3).rounded())
        func distance(_ r: CGRect) -> CGFloat {
            let dx = max(r.minX - point.x, 0, point.x - r.maxX)
            let dy = max(r.minY - point.y, 0, point.y - r.maxY)
            return dx * dx + dy * dy
        }
        guard let ecran = ecrans.min(by: { distance($0) < distance($1) }) else { return origine }
        let morceau = Reglages.tailleCreature
        origine.x = min(max(origine.x, ecran.minX - taille.width + morceau), ecran.maxX - morceau)
        origine.y = min(max(origine.y, ecran.minY - taille.height + morceau), ecran.maxY - morceau)
        return origine
    }
}
