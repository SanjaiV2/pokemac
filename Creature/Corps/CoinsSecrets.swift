import CoreGraphics
import Foundation

// Les coins secrets : de rares petites cachettes où on la surprend (règle d'or n° 3 : rare donc précieux).
// Swift pur : on calcule où sont les cachettes possibles à partir de la carte.

enum CoinSecret: Equatable, Sendable {
    /// Suspendue sous la barre de menu.
    case barreDeMenu
    /// Suspendue sous l'encoche de la caméra.
    case encoche
    /// À moitié cachée derrière le bord d'une fenêtre.
    case derriereFenetre(id: Int)
}

struct Cachette: Equatable, Sendable {
    let coin: CoinSecret
    /// Où sont ses pieds (coordonnées globales).
    let pieds: CGPoint
    /// Suspendue (elle tombe en partant) ou posée sur une plateforme.
    let plateforme: Plateforme?
    /// La partie de son corps visible : x minimum et maximum (globaux), le reste est « derrière ».
    let visibleXMin: CGFloat?
    let visibleXMax: CGFloat?
}

enum CoinsSecrets {
    /// Les cachettes possibles sur un écran.
    static func possibles(carte: CarteMonde, ecran index: Int) -> [Cachette] {
        guard let ecran = carte.ecrans.first(where: { $0.index == index }) else { return [] }
        let taille = Reglages.tailleCreature
        let suspendue = ecran.basBarreMenu - taille
        var cachettes: [Cachette] = []

        let x = ecran.cadre.minX + ecran.cadre.width * 0.72
        if ecran.encoche?.contains(CGPoint(x: x, y: ecran.cadre.maxY - 1)) != true {
            cachettes.append(Cachette(coin: .barreDeMenu, pieds: CGPoint(x: x, y: suspendue),
                                      plateforme: nil, visibleXMin: nil, visibleXMax: nil))
        }
        if let encoche = ecran.encoche {
            cachettes.append(Cachette(coin: .encoche, pieds: CGPoint(x: encoche.midX, y: suspendue),
                                      plateforme: nil, visibleXMin: nil, visibleXMax: nil))
        }

        // Une plateforme coupée par une fenêtre posée devant : elle se glisse à moitié derrière.
        for plateforme in carte.plateformes where plateforme.largeur >= taille && ecran.cadre.contains(CGPoint(x: plateforme.xMin, y: plateforme.y)) {
            for fenetre in carte.fenetres where fenetre.cadre.minY < plateforme.y && fenetre.cadre.maxY > plateforme.y + taille {
                if abs(fenetre.cadre.minX - plateforme.xMax) < 1 {
                    cachettes.append(Cachette(coin: .derriereFenetre(id: fenetre.id),
                                              pieds: CGPoint(x: plateforme.xMax, y: plateforme.y),
                                              plateforme: plateforme, visibleXMin: nil, visibleXMax: fenetre.cadre.minX))
                } else if abs(fenetre.cadre.maxX - plateforme.xMin) < 1 {
                    cachettes.append(Cachette(coin: .derriereFenetre(id: fenetre.id),
                                              pieds: CGPoint(x: plateforme.xMin, y: plateforme.y),
                                              plateforme: plateforme, visibleXMin: fenetre.cadre.maxX, visibleXMax: nil))
                }
            }
        }
        return cachettes
    }
}
